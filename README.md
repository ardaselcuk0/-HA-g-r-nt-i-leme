# FPGA Tabanlı Sivil İHA Gerçek Zamanlı Görüntü İşleme

TÜBİTAK 2209-A Üniversite Öğrencileri Araştırma Projesi. Sivil bir İHA senaryosu (ör. tarım alanı izleme, arama-kurtarma) için kameradan gelen görüntünün FPGA üzerinde gerçek zamanlı işlenmesi ve bu çıktıyla çalışan bir takip/konumlama kontrolcüsünün tasarlanması amaçlanır. Süre: 12 ay.

> Ana tema ve araştırma sorusu tartışılıyor: [#11](https://github.com/fpga-uav-team/fpga-uav-image-processing/issues/11). Başvuru takvimi bir sonraki 2209-A çağrısına göre güncellenecek: [#10](https://github.com/fpga-uav-team/fpga-uav-image-processing/issues/10).

**Donanım:** Sipeed Tang Nano 9K (GW1NR-9), Arduino Nano, Sharp GP2Y0A41SK0F IR mesafe sensörü
**Araçlar:** Gowin EDA, Icarus Verilog, MATLAB / Octave, Arduino IDE

## Proje durumu

| İş paketi | Ne yapıldı | Durum | Ayrıntı |
|---|---|---|---|
| 2.2 Fizibilite | Tang Nano 9K kaynak hesabı: klasik görüntü işleme sığıyor, tam kare CNN sığmıyor, 32×32 ROI sınıflandırıcı sığıyor | Tamamlandı | [docs/fizibilite](docs/fizibilite/tang_nano_9k_fizibilite.md) |
| 5.2 Ağırlık merkezi bloğu | `centroid.v`: akış halinde eşikleme + hedef merkezi, MATLAB modeliyle bit bit karşılaştırma testi var | Simülasyonda doğrulandı | [tests/centroid](tests/centroid/README.md) |
| 5.5 HIL düzeneği | Kamera yokken MATLAB → UART → FPGA → MATLAB test zinciri | Simülasyon testi hazır, kartta denenmedi | [tests/hil](tests/hil/README.md) |
| Sensör testi | Sharp IR ham sinyal kaydı, gürültü filtresi (medyan 3 + EMA 1/4), Arduino kayıt programı | Kalibrasyon bekliyor ([#9](https://github.com/fpga-uav-team/fpga-uav-image-processing/issues/9)) | [tests/sharp-ir-sensor](tests/sharp-ir-sensor/README.md) |
| 6.1 İrtifa modeli | Sensör ve filtre gecikmesinin irtifa döngüsünün kararlılığına etkisi | Varsayımsal parametrelerle ([#8](https://github.com/fpga-uav-team/fpga-uav-image-processing/issues/8)) | [control/irtifa_modeli](control/irtifa_modeli/README.md) |
| 3 Simülasyon ortamı | Gazebo / AirSim | Başlanmadı | `sim/` |
| 4 Görüntü işleme ve ML | Veri seti, hafif model | Başlanmadı | `ml/` |

## Öne çıkan sonuçlar

<table>
<tr>
<td width="50%"><img src="tests/sharp-ir-sensor/gurultu_filtresi.png" alt="Ham ve filtreli IR sinyali"></td>
<td width="50%"><img src="control/irtifa_modeli/faz_payi.png" alt="Filtre gecikmesine göre faz payı"></td>
</tr>
<tr>
<td>Sharp IR sensör: filtre, boş sahnedeki gürültüyü %28 azaltıyor, karşılığında yaklaşık 40 ms gecikme ekliyor.</td>
<td>Filtre gecikmesi arttıkça kararlı kalabilen en hızlı irtifa döngüsü yavaşlıyor (filtresiz 1,05 Hz, şu anki filtreyle 0,70 Hz).</td>
</tr>
</table>

## Ekip ve roller

| Rol | Kişi | Sorumluluk |
|---|---|---|
| Kontrol / Simülasyon | Arda | Proje koordinasyonu, başvuru metni, simülasyon ortamı, İHA dinamik modeli, kontrolcü tasarımı |
| FPGA Donanım | EE-1 | Kart kurulumu, kamera arayüzü, Verilog ön işleme ve ML çıkarım blokları, sentez ve zamanlama, HIL düzeneği |
| Görüntü İşleme / ML | EE-2 | Veri seti, OpenCV prototipi, hafif model ve nicemleme, doğruluk/hız karşılaştırması, poster ve demo |

## İş paketleri

İş kırılım yapısı (WBS), görev listesi, iş bölümü, zaman çizelgesi ve riskler [`docs/TUBITAK_IHA_WBS_ve_Gorevler.xlsx`](docs/TUBITAK_IHA_WBS_ve_Gorevler.xlsx) dosyasındadır.

| No | İş paketi | Ay | Klasör |
|---|---|---|---|
| 1 | Proje Yönetimi ve Başvuru | 1-12 | `docs/` |
| 2 | Sistem Tasarımı ve Gereksinimler | 2-3 | `docs/` |
| 3 | Simülasyon Ortamı (Gazebo / AirSim) | 3-5 | `sim/` |
| 4 | Görüntü İşleme ve ML | 4-10 | `ml/` |
| 5 | FPGA Uygulaması (Tang Nano 9K) | 3-10 | `fpga/` |
| 6 | Kontrolcü Tasarımı (PID / LQR) | 5-10 | `control/` |
| 7 | Entegrasyon ve Test | 10-11 | `tests/` |
| 8 | Raporlama ve Sunum | 12 | `docs/` |

<details>
<summary>WBS şeması</summary>

![WBS şeması](docs/wbs_semasi.png)

</details>

## Klasör yapısı

```
docs/
  fizibilite/          Tang Nano 9K kaynak hesabı (WBS 2.2)
  toplanti-notlari/    Toplantı notları
fpga/
  rtl/                 Verilog kaynakları (centroid, UART, HIL üst modülü)
  constraints/         Pin ve zamanlama kısıtları (.cst)
  tb/                  Testbench dosyaları
arduino/
  sharp_ir_kayit/      IR sensörü okuyup filtreleyen ve CSV gönderen Nano programı
control/
  irtifa_modeli/       İrtifa döngüsü modeli, gecikme ve filtre analizi (WBS 6.1)
tests/
  centroid/            centroid.v doğrulama testi (WBS 5.2)
  hil/                 UART ile donanım-döngüde test (WBS 5.5)
  sharp-ir-sensor/     Sensör kayıtları, filtre tasarımı, kalibrasyon
sim/                   İHA ve kamera simülasyonu (henüz boş)
ml/                    Veri seti açıklamaları ve model betikleri (henüz boş)
```

## Hızlı başlangıç

```bash
# FPGA ağırlık merkezi bloğunu simülasyonda doğrula (Octave + Icarus Verilog)
cd tests/centroid && ./run_centroid_test.sh

# HIL zincirini simülasyonda dene
cd tests/hil && ./run_hil_test.sh
```

```matlab
% IR sensör ham sinyalini çiz
cd tests/sharp-ir-sensor
Sinyal

% Filtre gecikmesinin irtifa döngüsüne etkisi
cd control/irtifa_modeli
irtifa_analizi_calistir
```

## Nasıl katkı verilir

1. Repoyu klonlayın: `git clone https://github.com/fpga-uav-team/fpga-uav-image-processing.git`
2. Her görev için ayrı dal açın, dal adına WBS numarasını yazın: `git checkout -b 5.2-sobel-filtre`
3. Küçük ve açıklamalı commit'ler atın: `5.2: sobel kenar bulma bloğu eklendi`
4. İşiniz bitince `main` dalına pull request açın, en az bir ekip arkadaşı inceledikten sonra birleştirin.
5. Sentez çıktıları, büyük veri setleri ve model ağırlıkları repoya eklenmez (`.gitignore` bunları dışarıda tutar).
6. Görev durumlarını aylık toplantıda Excel dosyasındaki "Görevler" sayfasında güncelleyin.
7. Açık işler ve sorular için [Issues](https://github.com/fpga-uav-team/fpga-uav-image-processing/issues) sayfasını kullanın.
