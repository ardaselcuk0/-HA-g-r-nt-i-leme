# Tang Nano 9K Fizibilite Analizi (WBS 2.2)

Bu not, projenin ana riskini ("ML modeli Tang Nano 9K kaynaklarına sığmayabilir") sayılarla değerlendirir. Bütün sayılar `fizibilite_hesabi.m` betiğiyle üretilmiştir. Varsayımları değiştirip yeniden çalıştırabilirsiniz:

```matlab
cd docs/fizibilite
s = fizibilite_hesabi();          % varsayılan: 50 MHz hesap saati, %50 çarpıcı verimi
s = fizibilite_hesabi(40, 0.3);   % daha kötümser senaryo
```

## Kart kaynakları (GW1NR-9)

| Kaynak | Miktar |
|---|---|
| LUT4 | 8640 |
| Flip-flop | 6480 |
| Blok RAM (BSRAM) | 26 blok × 18 Kbit ≈ 468 Kbit |
| 18×18 çarpıcı | 20 |
| PSRAM (paket içinde) | 64 Mbit |
| Kristal | 27 MHz (PLL ile yükseltilebilir) |

Kaynak: Sipeed Tang Nano 9K wiki ve datasheet (https://wiki.sipeed.com/hardware/en/tang/Tang-Nano-9K/Nano-9K.html).

## 1. Klasik görüntü işleme: rahat sığıyor

| Çözünürlük | Kare tamponu | BSRAM'e sığar mı? | 3×3 filtre satır tamponu |
|---|---|---|---|
| 160×120 | 150 Kbit | Evet | 2 BSRAM bloğu |
| 320×240 | 600 Kbit | Hayır (PSRAM gerekir) | 2 BSRAM bloğu |
| 640×480 | 2400 Kbit | Hayır (PSRAM gerekir) | 2 BSRAM bloğu |

- Eşikleme, ağırlık merkezi, Sobel gibi 3×3 filtreler **kare tamponu olmadan**, akış halinde çalışır. Bu durumda çözünürlükten bağımsız olarak yalnızca 0–2 BSRAM bloğu yeter.
- Ölçülmüş bir örnek: `5.2-esik-agirlik-merkezi` dalındaki `centroid.v` bloğunun Yosys ile `synth_gowin` sentezi yaklaşık **940 LUT eşdeğeri (~%11)**, **431 FF (~%7)** ve **0 BSRAM** kullanıyor. Bu bir ön tahmin; kesin değer Gowin EDA sentez raporundan alınmalı.
- 640×480 @ 60 fps bile saniyede ~18,4 milyon piksel eder, bu da piksel başına bir saat çevrimiyle rahatça işlenir.

## 2. CNN: Tam kare dedektör sığmıyor, küçük bölge (ROI) sınıflandırıcı sığıyor

Varsayımlar: 20 çarpıcı × 50 MHz × %50 verim = **500 milyon MAC/s**, int8 ağırlıklar.

| Model | İşlem (milyon MAC) | Ağırlık | En büyük aktivasyon | BSRAM'e sığar mı? | Teorik üst sınır FPS |
|---|---|---|---|---|---|
| A) Mikro CNN, 32×32 ROI, 3 katman | 0,66 | 6,8 KB | 10 KB | Evet, rahat | ~750 |
| B) Küçük CNN, 64×64 ROI, 4 katman | 3,25 | 16,8 KB | 40 KB | Sınırda (kartın neredeyse tamamı) | ~150 |
| C) Tam kare 160×120 dedektör | 58,2 | 59 KB | 375 KB | **Hayır** | ~8,6 |

Yorum:

- **C sığmıyor.** Tek bir katmanın aktivasyonları bile (~3000 Kbit) tüm BSRAM'in (468 Kbit) altı katı. PSRAM'e taşınsa bile hız ancak ~8 fps civarında kalır ve PSRAM erişimi bunu daha da düşürür. YOLO benzeri tam kare nesne tespiti bu kartta gerçekçi değil.
- **B kâğıt üstünde sığıyor ama pratikte sığmaz.** BSRAM'in bir kısmı satır tamponu, FIFO ve UART için gerekeceğinden kullanılabilir alan yaklaşık yarısıdır.
- **A rahat sığıyor ve çok hızlı.**

## 3. Kamera yokken UART ile test (HIL) hızı

| Baud | 160×120 | 320×240 | 640×480 |
|---|---|---|---|
| 115200 | 0,6 fps | 0,15 fps | 0,04 fps |
| 1 Mbaud | 5,2 fps | 1,3 fps | 0,33 fps |
| 3 Mbaud | 15,6 fps | 3,9 fps | 0,98 fps |

UART ile besleme **doğruluk** testleri için yeterlidir (160×120'de birkaç fps), ama **gecikme ölçümü** için uygun değildir. Gecikme ölçümleri gerçek kamerayla yapılmalıdır. Kartın USB-UART köprüsünün desteklediği en yüksek hız denenerek ölçülmelidir.

## Öneriler

1. **Hibrit mimari:** Klasik görüntü işleme (eşik ya da kenar + ağırlık merkezi) tam karede hedef adayını bulur. Adayın etrafından kesilen 32×32'lik bölge Mikro CNN'e (model A) verilir ve CNN "hedef mi, değil mi" sınıflandırması yapar. Böylece ML projede kalır, kart da yeterli olur.
2. **WBS 5.3 ("ML çıkarım bloğu") güncellenmeli:** "Tam kare nesne tespiti" yerine "ROI sınıflandırıcı (≤32×32, int8)" olarak tanımlanmalı.
3. **Risk tablosu güncellenmeli:** "ML modelinin sığmaması" riskine sayısal gerekçe eklenmeli; önlem olarak hibrit mimari yazılmalı.
4. **Tam kare dedektör şartsa** daha büyük bir kart gerekir. Sipeed'in Tang Nano 20K kartında 20736 LUT, Tang Primer 20K kartında 828 Kbit BSRAM var. Bu durumda bütçe kararı erken verilmeli.

## Sınırlamalar

- Çarpıcı verimi (%50) ve saat frekansı (50 MHz) varsayımdır. Gerçek değerler, tasarım sentezlendikten sonra zamanlama raporundan okunmalıdır.
- GW1NR-9'un DSP blokları 9×9 modunu da destekliyor. int8 işlemlerde bu modla çarpıcı başına daha fazla işlem yapılabilir, yani yukarıdaki MAC bütçesi kötümser bir tahmin olabilir. Datasheet'ten doğrulanmalıdır.
- PSRAM bant genişliği kullanılan IP'ye bağlıdır ve ayrıca ölçülmelidir.
