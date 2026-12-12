# FPGA Tabanlı Sivil İHA Gerçek Zamanlı Görüntü İşleme

TÜBİTAK 2209-A Üniversite Öğrencileri Araştırma Projesi. Sivil bir İHA senaryosu (ör. tarım alanı izleme, arama-kurtarma) için kameradan gelen görüntünün FPGA üzerinde gerçek zamanlı işlenmesi ve bu çıktıyla çalışan bir takip/konumlama kontrolcüsünün tasarlanması amaçlanır. Süre: 12 ay.

İş kırılım yapısı (WBS), görev listesi, iş bölümü, zaman çizelgesi ve riskler `docs/TUBITAK_IHA_WBS_ve_Gorevler.xlsx` dosyasındadır.

![WBS şeması](docs/wbs_semasi.png)

## Ekip ve roller

| Rol | Kişi | Sorumluluk |
|---|---|---|
| Kontrol / Simülasyon | Arda | Proje koordinasyonu, başvuru metni, simülasyon ortamı, İHA dinamik modeli, kontrolcü tasarımı |
| FPGA Donanım | EE-1 | Kart kurulumu, kamera arayüzü, Verilog ön işleme ve ML çıkarım blokları, sentez ve zamanlama, HIL düzeneği |
| Görüntü İşleme / ML | EE-2 | Veri seti, OpenCV prototipi, hafif model ve nicemleme, doğruluk/hız karşılaştırması, poster ve demo |

## İş paketleri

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

## Klasör yapısı

```
docs/               WBS dosyası, başvuru metni, raporlar, toplantı notları
sim/                İHA ve kamera simülasyonu, test senaryoları
ml/veri/            Veri seti açıklamaları (büyük veri dosyaları repoya konmaz)
ml/modeller/        Eğitim ve nicemleme betikleri
fpga/rtl/           Verilog kaynak kodları
fpga/constraints/   Pin ve zamanlama kısıtları (.cst, .sdc, .xdc)
fpga/tb/            Testbench dosyaları
control/            Kontrolcü modelleri ve analizleri
tests/              Uçtan uca ve HIL test betikleri
```

## Nasıl katkı verilir

1. Repoyu klonlayın: `git clone <repo-adresi>`
2. Her görev için ayrı dal açın, dal adına WBS numarasını yazın: `git checkout -b 5.2-sobel-filtre`
3. Küçük ve açıklamalı commit'ler atın: `5.2: sobel kenar bulma bloğu eklendi`
4. İşiniz bitince `main` dalına pull request açın, en az bir ekip arkadaşı inceledikten sonra birleştirin.
5. Sentez çıktıları, büyük veri setleri ve model ağırlıkları repoya eklenmez (`.gitignore` bunları dışarıda tutar).
6. Görev durumlarını aylık toplantıda Excel dosyasındaki "Görevler" sayfasında güncelleyin.
