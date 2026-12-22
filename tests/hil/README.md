# Kamera yokken test düzeneği: UART ile HIL (WBS 5.5)

Kamera gelmeden FPGA'daki görüntü işleme hattını **gerçek kart üzerinde** test etmek için kurulan düzenek. MATLAB bir görüntü üretir ve USB-UART üzerinden Tang Nano 9K'ya gönderir. FPGA `centroid.v` ile hedefin merkezini bulur, sonucu geri yollar. MATLAB da bu sonucu kendi referans modeliyle karşılaştırır.

```
MATLAB --(0xA5, eşik, 160x120 piksel)--> UART --> uart_rx --> centroid --> uart_tx --> UART --(10 baytlık sonuç)--> MATLAB
```

## Dosyalar

| Dosya | Görev |
|---|---|
| `fpga/rtl/hil_top.v` | Kartın üst modülü: UART alma/gönderme, kare çözme, LED'ler |
| `fpga/rtl/uart_rx.v`, `uart_tx.v` | 8N1 UART (115200 baud, 27 MHz) |
| `fpga/constraints/tangnano9k_hil.cst` | Pin atamaları |
| `fpga/tb/tb_hil_top.v` | Simülasyon testbench'i (PC'nin rolünü oynar) |
| `tests/hil/hil_build_frame_packet.m` | Görüntü → gönderilecek baytlar |
| `tests/hil/hil_parse_results.m` | FPGA'dan gelen baytlar → sonuçlar (kontrol baytı denetimi) |
| `tests/hil/hil_centroid_demo.m` | **Gerçek kartla canlı test (MATLAB)** |
| `tests/hil/generate_hil_vectors.m`, `compare_hil_results.m`, `run_hil_test.sh` | Simülasyon testi |

## Protokol

PC → FPGA: `0xA5`, `eşik`, ardından 160×120 = 19200 piksel bayt (satır satır).
FPGA → PC (10 bayt): `0x5A`, `bayraklar` (bit0 = hedef bulundu), `cx` (2 bayt), `cy` (2 bayt), `n` (3 bayt), `kontrol` (bayt 2–9'un XOR'u).
`cx`, `cy` 4 kesir bitli sabit noktadır: piksel = değer / 16. Gönderim yarıda kalırsa FPGA 100 ms sonra kareyi iptal edip yeni `0xA5` bekler.

## 1. Simülasyonda test (karta yüklemeden önce)

```bash
cd tests/hil
./run_hil_test.sh
```

Senaryo: başta çöp baytlar, piksel değerleri arasında 0xA5 bulunan kareler, boş kare, eşiği 0xA5 olan kare, yarıda kesilen bir kare ve uzun bekleme, ardından yine normal kareler. Beklenen çıktı: `GECTI: 8 paketin hepsi dogru`.

## 2. Gowin EDA ile karta yükleme

1. Gowin EDA'da yeni proje açın. Cihaz: **GW1NR-LV9QN88PC6/I5**, seri GW1NR, alt seri GW1NR-9C. Kartın üzerindeki çip yazısıyla karşılaştırın; bazı kartlar UV9 sürümüdür.
2. Projeye şu dosyaları ekleyin: `fpga/rtl/` altındaki `seq_divider.v`, `centroid.v`, `uart_rx.v`, `uart_tx.v`, `hil_top.v` ve `fpga/constraints/tangnano9k_hil.cst`.
3. Project → Configuration → Synthesize → Top Module: `hil_top`.
4. Run All (Synthesize + Place & Route). Gowin bir pinin "dual-purpose" olduğunu söyleyip hata verirse, Configuration → Place & Route → Dual-Purpose Pin altında ilgili seçeneği işaretleyin.
5. Programmer ile SRAM moduna yükleyin. Kart çalışınca **LED0 yaklaşık 1,2 saniyede bir yanıp söner**.

## 3. MATLAB ile canlı test

```matlab
serialportlist("available")          % Tang Nano'nun portunu bulun
cd tests/hil
s = hil_centroid_demo('COM5');       % kendi port adınızı yazın
```

Her karede ekranda MATLAB'ın sonucu yeşil daire, FPGA'nın sonucu kırmızı artı olarak çizilir. İkisi üst üste düşmeli ve komut penceresinde her kare için `AYNI` yazmalıdır. 115200 baud'da kare başına yaklaşık 1,7 saniye sürer, çünkü süreyi UART belirler, FPGA'nın işlem süresi bunun yanında ihmal edilebilir.

LED'ler: LED1 = son karede hedef bulundu, LED2 = her sonuçta durum değiştirir, LED3 = kare alınıyor. S1 butonu reset görevi görür.

## Sorun giderme

| Belirti | Olası neden |
|---|---|
| LED0 yanıp sönmüyor | Tasarım yüklenmedi ya da S1 basılı kaldı |
| "FPGA'dan yanıt gelmedi" | Yanlış COM portu (kart iki port gösterebilir, diğerini deneyin) ya da baud uyuşmazlığı |
| LED3 sürekli yanıyor | Kare eksik gönderildi; 100 ms sonra kendiliğinden sıfırlanmalı |
| Sonuçlar "FARKLI" | Bu dosyaya not alıp ekibe bildirin, simülasyonda olmayan bir durum demektir |

## Doğrulama durumu

- Simülasyon: 8 karenin hepsi doğru. Zaman aşımı mantığı bilerek kapatıldığında test hatayı yakalıyor.
- Açık kaynak araçlarla (Yosys + nextpnr-gowin) GW1NR-9C için yerleştirme ve yönlendirme tamamlandı. Kartın yaklaşık %19'u kullanılıyor ve tasarım en fazla ~70 MHz'de çalışabiliyor; 27 MHz hedefi rahatça karşılanıyor. Kesin değerleri Gowin EDA raporu verecektir.
- **Gerçek kart üzerinde henüz denenmedi.** İlk deneme sonucunu buraya ekleyin.
