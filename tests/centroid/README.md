# centroid.v testi (WBS 5.2)

Akış halinde eşikleme + ağırlık merkezi bloğunun (`fpga/rtl/centroid.v`) MATLAB/Octave referans modeline karşı bit bit doğrulanması.

## Blok ne yapıyor?

Kameradan gelen gri seviye pikseller kare tamponuna yazılmadan, geldikleri anda işlenir:

1. `pix >= thresh` olan pikseller "hedef pikseli" sayılır.
2. Kare boyunca `Sx = Σx`, `Sy = Σy`, `N = hedef piksel sayısı` biriktirilir.
3. Karenin son pikselinde (`eof`) iki sıralı bölücü çalışır: `cx = floor(Sx·16/N)`, `cy = floor(Sy·16/N)`.
   Çıkış 4 kesir bitli sabit noktadır (1/16 piksel çözünürlük). Piksel cinsinden konum `cx/16`.
4. `N < MIN_PIX` ise hedef yok sayılır (`found = 0`).

Bellek kullanımı sıfırdır (BSRAM gerekmez). Sonuç, karenin son pikselinden yaklaşık 38 saat çevrimi sonra hazırdır (27 MHz'de ~1,4 µs).

## Arayüz

| Sinyal | Yön | Açıklama |
|---|---|---|
| `pix_valid` | giriş | Bu çevrimde geçerli piksel var |
| `pix[7:0]` | giriş | Gri seviye piksel |
| `sof` / `eol` / `eof` | giriş | Karenin ilk pikseli / satırın son pikseli / karenin son pikseli |
| `thresh[7:0]` | giriş | Eşik değeri |
| `res_valid` | çıkış | Sonuç hazır (1 çevrimlik darbe) |
| `found`, `cx`, `cy`, `count` | çıkış | Hedef bulundu mu, konum (Q.4), piksel sayısı |

Varsayılan parametreler 640×480'e kadar çözünürlüğü destekler.

## Testi çalıştırma

Linux / WSL / macOS (Octave + Icarus Verilog):

```bash
cd tests/centroid
./run_centroid_test.sh
```

MATLAB ile (Windows):

1. MATLAB'da `tests/centroid` klasörüne geç: `generate_centroid_vectors('out')`
2. Komut satırında aynı klasörde:
   ```
   iverilog -g2012 -o out/sim.vvp ../../fpga/rtl/seq_divider.v ../../fpga/rtl/centroid.v ../../fpga/tb/tb_centroid.v
   vvp -n out/sim.vvp +STIM=out/stimulus.hex +RES=out/rtl_results.txt +THRESH=128
   ```
3. MATLAB'da: `compare_centroid_results('out')`

Icarus Verilog Windows kurulumu: https://bleyer.org/icarus/

## Test kapsamı

51 kare (160×120): boş kare, eşik sınırı (127/128), `MIN_PIX-1` ve `MIN_PIX` boyutunda leke, dört köşe, ince yatay/dikey çizgi, tamamen parlak kare ve gürültülü arka plan üzerinde 40 rastgele daire. Testbench pikseller arasına rastgele boşluklar (`pix_valid = 0`) koyar.

Testin hata yakalayabildiği kontrol edildi: eşik karşılaştırması `>=` yerine `>` yapıldığında test **KALDI** sonucu veriyor.
