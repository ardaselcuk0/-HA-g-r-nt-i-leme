# Sharp IR sensör: gürültü filtresi tasarımı

`hareket_5_25cm.csv` kaydı üzerinde tasarlanmış, gerçek zamanlı çalışabilen (nedensel) iki aşamalı filtre.

```matlab
cd tests/sharp-ir-sensor
s = gurultu_filtresi();     % tabloyu yazdırır, grafiği gurultu_filtresi.png olarak kaydeder
```

![Ham ve filtreli sinyal](gurultu_filtresi.png)

## Önerilen filtre

1. **Hareketli medyan, N = 3:** Son 3 örneğin ortancası alınır. Tek tük sivri sıçramaları siler.
2. **Üstel ortalama (EMA), α = 1/4:** `y = y + (x - y) / 4`. Bölme yerine 2 bit sağa kaydırma kullanılır, kayan nokta gerekmez. Kesim frekansı yaklaşık 4,6 Hz.

Arduino'ya ya da FPGA'ya doğrudan taşınabilir. Betikteki `ema_kaydirma` fonksiyonu tamsayı aritmetiğiyle (8 kesir bit) çalıştığı için gömülü gerçeklemeyle aynı sonucu verir.

## Sonuçlar (ADC birimi, 1 birim ≈ 4,9 mV)

| | Ham | Filtreli | Değişim |
|---|---|---|---|
| Boş sahne gürültüsü (std, 0–30 s) | 8,0 | 5,8 | %28 azalma |
| Hedef sabitken gürültü (std, 41,5–46,5 s) | 2,4 | 2,0 | %16 azalma |
| Eklenen gecikme | 0 | ~40 ms | |

Betik 20 farklı (N, α) birleşimini dener ve hepsinin sonucunu tablo halinde yazdırır. Daha güçlü filtreler gürültüyü biraz daha azaltır ama gecikmeyi hızla artırır. Örneğin N = 7, α = 1/16 ile gürültü 1,6'ya iner, ama gecikme 150 ms'ye çıkar. Sensör bir kontrol döngüsünde kullanılacaksa gecikme gürültüden daha önemlidir.

## Veriden çıkan önemli bulgular

1. **Hedef menzil içindeyken sensör zaten oldukça temiz.** Gürültü yaklaşık 2,4 ADC birimi, yani 12 mV civarında. Filtre bunu ancak %16 azaltabiliyor.
2. **Asıl "gürültü" sensörün önü boşken ortaya çıkıyor** (~0,2 V civarı). Bu bölgedeki dalgalanmalar yavaş değişen (düşük frekanslı) bir sinyal, filtreyle temizlenemez. Doğru yaklaşım bu bölgeyi filtrelemek değil, **"menzil dışı / hedef yok"** olarak işaretlemektir. Bunun için kalibrasyon sırasında bir eşik belirlenmeli.
3. **4 cm'den yakın mesafede çıkış yeniden düşer.** Sharp sensörlerin bilinen bir özelliği: çok yakın ile uzak aynı gerilimi verebilir. Kayıtta 35–36 s arasında ~3,2 V görülen tepe büyük ihtimalle bu bölgeye çok yakın. Mekanik tasarımda hedefin 4 cm'den yakına gelmemesi sağlanmalı.
4. **Sensör yaklaşık 16,5 ms'de bir yeni ölçüm üretir**, kayıt ise 10 ms'de bir alınmış. Ardışık örneklerin bir kısmı aynı ölçümün tekrarıdır. Bu bir sorun değil, ama "örnekleme hızı = 100 Hz" diye düşünülmemeli.
5. **Örnekleme aralığı 9–11 ms arasında oynuyor.** Filtre için sorun değil. Hassas zamanlama gerekirse Arduino'da `delay()` yerine zamanlayıcı kesmesi kullanılmalı.

## Donanım önerisi

Üretici, sensörün güç hattını kararlı tutmak için Vcc ile GND arasına, sensöre yakın, **en az 10 µF** bir kondansatör konmasını öneriyor. Sensör kısa ve yüksek akımlı darbeler çektiği için bu, sıçramaları kaynağında azaltır. Kondansatörle yeni bir kayıt alınıp aynı betikle karşılaştırılması önerilir.

## Sonraki adım: kalibrasyon

Bilinen mesafelerde (örneğin 4, 6, 8, … 30 cm) birer sabit kayıt alınırsa gerilim–mesafe eğrisi uydurulabilir. Datasheet'e göre çıkış yaklaşık olarak 1/mesafe ile doğrusaldır. Aynı kayıtlar filtre performansını farklı mesafelerde de gösterir.

## Arduino / C gerçeklemesi

Filtrenin C hali `arduino/sharp_ir_kayit/ir_filtre.h` dosyasında. PC'de test edilip MATLAB modeliyle karşılaştırıldı:

```bash
cd tests/sharp-ir-sensor
gcc -O2 -I../../arduino/sharp_ir_kayit -o ir_filtre_test ir_filtre_test.c
./ir_filtre_test hareket_5_25cm.csv c_cikis.txt
```
```matlab
filtre_c_karsilastir('c_cikis.txt')   % GECTI: 11233 örneğin hepsi bit bit aynı
```

Kalibrasyon adımları için: `KALIBRASYON.md`
