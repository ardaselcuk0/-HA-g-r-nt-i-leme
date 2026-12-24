# Sharp IR sensör: kalibrasyon adımları

Amaç: ham ADC değerini santimetreye çevirmek ve "menzil dışı / çok yakın" durumlarını otomatik ayırmak.

## Gerekenler

- Arduino Nano + GP2Y0A41SK0F + **Vcc–GND arasında sensöre yakın en az 10 µF kondansatör**
- Arduino'da `arduino/sharp_ir_kayit/sharp_ir_kayit.ino` yüklü
- Cetvel ya da şerit metre, düz ve mat beyaz bir hedef (karton olur)
- Sensörü sabit tutacak bir düzenek (bant, mengene, 3D baskı tutucu)
- MATLAB R2019b veya üstü

## 1. Kayıt (her mesafe ~5 saniye)

Mesafeyi **sensörün ön yüzünden** hedefe kadar ölçün. Hedef sensöre dik dursun.

```matlab
cd tests/sharp-ir-sensor
ir_kayit_al('COM4', 4);    % hedef 4 cm'de, 5 s kayit
ir_kayit_al('COM4', 6);
ir_kayit_al('COM4', 8);
% ... 2 cm arayla ...
ir_kayit_al('COM4', 30);
```

Toplam 14 kayıt, yaklaşık 10 dakika sürer. Kayıtlar `kalibrasyon_kayitlari/mesafe_XXcm.csv` olarak kaydedilir. Port adını `serialportlist("available")` ile bulabilirsiniz.

İpuçları:
- Kayıt sırasında hedefe ve sensöre dokunmayın.
- Doğrudan güneş ışığı ve parlak lambalardan uzak durun.
- Bir kaydı tekrarlamak isterseniz aynı komutu yeniden çalıştırın, dosyanın üzerine yazılır.

## 2. Model uydurma

```matlab
kal = kalibrasyon('kalibrasyon_kayitlari');
```

Betik şunları yapar:
- Her kaydı aynı filtreden geçirip (medyan 3 + EMA 1/4) ortalama ADC değerini bulur.
- `adc = K / (d + D0) + C` modelini uydurur ve her noktadaki hatayı cm cinsinden yazdırır.
- Her mesafede ham gürültünün kaç cm'ye karşılık geldiğini hesaplar. Uzaklaştıkça eğri yatıklaştığı için aynı ADC gürültüsü daha büyük mesafe hatası demektir.
- `kalibrasyon_sonuc.h` dosyasını ve `kalibrasyon.png` grafiğini üretir.

Beklenen: uydurma hatası birkaç milimetre düzeyinde olmalı. "ADC mesafeyle birlikte hep azalmalı" uyarısı çıkarsa o kaydı tekrarlayın.

## 3. Arduino'ya yükleme

`kalibrasyon_kayitlari/kalibrasyon_sonuc.h` dosyasını `arduino/sharp_ir_kayit/` klasörüne kopyalayıp programı yeniden yükleyin. Program dosyayı kendiliğinden bulur ve `mesafe_mm` sütununu doldurmaya başlar:

| durum | Anlamı |
|---|---|
| 0 | Geçerli ölçüm |
| 1 | Menzil dışı (uzak ya da hedef yok) |
| 2 | Çok yakın (4 cm altı, mesafe belirsiz) |
| 9 | Kalibrasyon dosyası yok |

## Kodun doğrulanması

`kalibrasyon_sentetik_test()` kalibrasyon kodunu bilinen parametrelerle üretilmiş **yapay** veriyle test eder ve parametreleri doğru geri buluyor. Bu yapay eğri gerçek sensörü temsil etmez, yalnızca kodu test etmek içindir. Gerçek sabitler mutlaka sensörle alınan kayıtlardan çıkarılmalıdır.
