# İrtifa döngüsü: sensör + filtre gecikmesinin etkisi

Arda'nın sorusu: *"Drone/İHA'nın dinamik modeline bizim filtre bağlanınca ne oluyor?"*

Bu klasör, Sharp IR sensörü ve gürültü filtresinin (`arduino/sharp_ir_kayit/ir_filtre.h`) bir irtifa kontrol döngüsünün geri besleme yoluna girdiğinde kararlılığı ve performansı nasıl etkilediğini MATLAB ile inceler. Ek toolbox gerekmez.

```matlab
cd control/irtifa_modeli
irtifa_analizi_calistir      % tablolar + 3 grafik
```

> **Önemli:** `irtifa_parametreleri.m` içinde `[VARSAYIM]` ile işaretli değerler (kütle 1,2 kg, motor zaman sabiti 50 ms, uçuştaki gürültü) gerçek drone'dan değil, tipik değerlerden alınmıştır. **Arda'dan gelecek gerçek değerlerle güncellenmelidir.** Aşağıdaki sayılar bu varsayımlara göredir; eğilimler geçerli olsa da kesin değerler değişecektir.

## Model

| Blok | Model |
|---|---|
| Drone (irtifa, askıda durma etrafında) | z(s)/T(s) = 1/(m·s²) |
| Motor + pervane | 1/(τm·s + 1) |
| Kontrolcü | PD: Kd·(s + ωz)/(τd·s + 1), ωz = ωc/4 |
| Sensör | Her 16,5 ms'de ölçüm, çıkışa en fazla 5 ms'de yansır (datasheet) |
| Arduino | 10 ms'de bir okuma, filtre, kontrol |
| Filtre (s karşılığı) | EMA(α): ayrık α/(1−(1−α)z⁻¹) ≈ 1/(τs+1), α = 1/4 için τ ≈ 35 ms. Medyan(N): doğrusal değil; küçük sinyallerde ≈ (N−1)/2 örnek gecikme |

Frekans analizi bu doğrusal yaklaşımları kullanır. Zaman benzetiminde ise her şey gerçek haliyle (medyan, örnekleme, sensör döngüsü, gürültü ve sıçramalar) uygulanır.

## Sonuç 1: Filtre, döngünün ulaşabileceği hızı sınırlıyor

![Faz payı](faz_payi.png)

| Filtre | Sensör yolu gecikmesi | 45° faz payıyla en hızlı döngü |
|---|---|---|
| Filtre yok | 23 ms | 6,6 rad/s (1,05 Hz) |
| Medyan(3) | 33 ms | 5,8 rad/s (0,92 Hz) |
| EMA(1/4) | 53 ms | 4,8 rad/s (0,76 Hz) |
| **Medyan(3)+EMA(1/4)** (şu anki) | **63 ms** | **4,4 rad/s (0,70 Hz)** |
| Medyan(5)+EMA(1/8) | 113 ms | 3,1 rad/s (0,49 Hz) |

Filtre gecikmesi arttıkça, aynı kararlılık payını korumak için döngünün yavaşlatılması gerekiyor. Filtresiz duruma bile 23 ms gecikme giriyor; bunun kaynağı sensörün kendi ölçüm döngüsü ve örnekleme.

## Sonuç 2: Yavaş döngüde filtre, motorları korur

![Benzetim wc=4,4](irtifa_benzetim_wc044_g3.png)

Aynı PD kontrolcü (ωc = 4,4 rad/s), 3 kat gürültü (uçuştaki koşulları temsilen), 10 → 20 cm basamak:

| Filtre | Aşım | İrtifa salınımı (RMS) | Motor komutu titreşimi (std) |
|---|---|---|---|
| Filtre yok | %6,9 | 3,4 mm | 3,68 N |
| Medyan(3) | %7,0 | 3,3 mm | 2,26 N |
| EMA(1/4) | %7,1 | 3,7 mm | 1,02 N |
| **Medyan(3)+EMA(1/4)** | **%7,4** | **3,5 mm** | **0,76 N** |
| Medyan(5)+EMA(1/8) | %9,1 | 5,2 mm | 0,36 N |

Bu hızda filtre irtifayı neredeyse etkilemiyor, ama **motorlara giden titreşimi yaklaşık 5 kat azaltıyor**. Filtresiz sistemde sensör gürültüsü doğrudan motor komutuna geçiyor. Bu da motorların ısınması, gereksiz enerji tüketimi ve gövde titreşimi demek. En güçlü filtre ise irtifa hatasını artırmaya başlıyor.

## Sonuç 3: Hızlı döngüde filtre kararsızlığa yol açar

![Benzetim wc=14](irtifa_benzetim_wc140_g1.png)

Kontrolcü daha agresif ayarlandığında (ωc = 14 rad/s):
- Filtre yok: %12 aşım, kararlı
- Medyan(3): %19 aşım, kararlı
- EMA(1/4): büyüyerek salınıyor
- Medyan(3)+EMA(1/4) ve Medyan(5)+EMA(1/8): **kararsız** (drone kontrolü kaybeder)

## Görsel demo: drone düellosu

```matlab
drone_duello            % agresif kontrolcü (14 rad/s): 3 drone yan yana
drone_duello(14, true)  % ayrıca drone_duello.mp4 olarak kaydeder
drone_duello(4.4)       % yavaş kontrolcü: üçü de kararlı, fark motor titreşiminde
```

Aynı PD kontrolcü, tek fark sensör filtresi. 14 rad/s'de filtresiz ve Medyan(3)'lü drone 20 cm'ye oturuyor; Medyan(5)+EMA(1/8)'li drone yaklaşık 1,4 s'de kontrolü kaybedip yere çakılıyor. Pervanelerin titremesi, motor komutundaki ani değişimlerle orantılı.

## Çıkarımlar

1. **Filtre ve kontrolcü birlikte tasarlanmalı.** Filtre tek başına "iyi" ya da "kötü" değildir. Şu anki filtre (Medyan(3)+EMA(1/4)) 0,7 Hz'e kadar olan bir irtifa döngüsü için uygun, daha hızlısı için fazla gecikmeli.
2. **Medyan, EMA'dan daha "ucuz".** Sıçramaları silerken çok daha az gecikme ekliyor. Hızlı bir döngü gerekirse EMA zayıflatılıp yalnızca medyan bırakılabilir.
3. **Sensörün kendi gecikmesi (~23 ms) değiştirilemez.** Daha hızlı irtifa kontrolü gerekirse daha hızlı bir sensör gerekir. Ayrıca bu sensörün menzili en fazla 30 cm olduğu için yalnızca iniş ya da yere yakın uçuş için uygun.

## Modelde olmayanlar (sonraki adımlar)

- Gerçek kütle, motor zaman sabiti, itki eğrisi, kontrolcü yapısı ve kazançları **(Arda'dan)**
- Yer etkisi (30 cm altında itki artışı); bu sensörün çalıştığı aralık tam bu bölge
- Motor doygunluğu (itki sınırları). Kararsız durumlardaki çok büyük itki değerleri bu yüzden gerçekçi değil
- İntegral terimi (askıda itki ileri beslemeyle dengelenmiş varsayılıyor)
- Drone yatınca sensörün eğik ölçmesi
