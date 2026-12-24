# sharp_ir_kayit (Arduino Nano / Uno)

Sharp GP2Y0A41SK0F'yi 10 ms'de bir okur, gürültü filtresinden geçirir, kalibrasyon varsa mesafeyi hesaplar ve sonuçları seri porttan CSV olarak gönderir (115200 baud).

```
t_ms,adc,filtre_x256,mesafe_mm,durum
```

| Dosya | Görev |
|---|---|
| `sharp_ir_kayit.ino` | Ana program |
| `ir_filtre.h` | Medyan(3) + EMA(1/4) filtresi. Saf C ve tamsayı aritmetiği kullanır; MATLAB modeliyle bit bit aynı sonucu verir. |
| `kalibrasyon_sonuc.h` | (isteğe bağlı) `kalibrasyon.m`'nin ürettiği sabitler. Varsa program kendiliğinden kullanır. |

Bağlantı: Vcc → 5V, GND → GND, Vo → A0. Sensörün yanına, Vcc–GND arasına en az 10 µF kondansatör takın.

Kayıt almak ve kalibre etmek için: `tests/sharp-ir-sensor/KALIBRASYON.md`

## Doğrulama durumu

- `ir_filtre.h`, Arda'nın 112 saniyelik kaydının 11233 örneğinin hepsinde MATLAB modeliyle bit bit aynı sonucu veriyor (`tests/sharp-ir-sensor/ir_filtre_test.c` + `filtre_c_karsilastir.m`).
- Program ATmega328P (Nano) için avr-gcc 7.3 ile uyarısız derleniyor. Kalibrasyonsuz hali ~0,8 KB, kalibrasyonlu hali ~2 KB yer tutuyor (Nano'da 32 KB var).
- **Gerçek kartta henüz denenmedi.**
