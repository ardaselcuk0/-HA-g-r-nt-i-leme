# Sharp GP2Y0A41SK0F IR mesafe sensörü testleri

Arduino Nano'ya bağlı Sharp GP2Y0A41SK0F (4–30 cm) analog IR mesafe sensörünün ham sinyal kaydı, gürültü filtresi tasarımı ve kalibrasyonu.

Bağlantı: Vcc → 5V, GND → GND, Vo → A0. Vcc–GND arasında, sensöre yakın en az 10 µF kondansatör.

## Sıra

1. **Ham sinyal:** `hareket_5_25cm.csv`, el 5–25 cm arasında ileri geri hareket ettirilirken 10 ms aralıkla alınmış 112 saniyelik kayıt (11233 örnek, sütunlar `t_ms,adc`). `Sinyal.m` bu kaydı voltaj olarak çizer, `Sinyal.pdf` çıktısıdır.
2. **Filtre:** [FILTRE.md](FILTRE.md). Medyan(3) + EMA(1/4), yaklaşık 40 ms gecikme.
3. **Kalibrasyon:** [KALIBRASYON.md](KALIBRASYON.md). 4–30 cm arası 14 kayıt, ADC → mm dönüşümü. Kayıtlar henüz alınmadı ([#9](https://github.com/fpga-uav-team/fpga-uav-image-processing/issues/9)).

## Dosyalar

| Dosya | Görev |
|---|---|
| `hareket_5_25cm.csv` | Ham sinyal kaydı |
| `Sinyal.m`, `Sinyal.pdf` | Ham sinyal grafiği |
| `FILTRE.md` | Filtre tasarımı ve sonuçları |
| `gurultu_filtresi.m`, `gurultu_filtresi.png` | Filtre denemesi ve grafiği |
| `ir_filtre_matlab.m` | Arduino'daki C filtresinin birebir MATLAB modeli |
| `ir_filtre_test.c`, `filtre_c_karsilastir.m` | C ve MATLAB filtresinin bit bit karşılaştırması |
| `KALIBRASYON.md` | Kalibrasyon adımları |
| `ir_kayit_al.m` | Arduino'dan bilinen bir mesafede kayıt alır |
| `kalibrasyon.m` | Kayıtlardan eğri uydurur, `kalibrasyon_sonuc.h` üretir |
| `kalibrasyon_sentetik_test.m` | Kalibrasyon betiğinin sentetik veriyle testi |

Arduino programı: [`arduino/sharp_ir_kayit`](../../arduino/sharp_ir_kayit/README.md)
