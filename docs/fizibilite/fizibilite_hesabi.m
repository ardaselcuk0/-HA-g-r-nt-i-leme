function sonuc = fizibilite_hesabi(f_clk_mhz, verim)
%FIZIBILITE_HESABI  Tang Nano 9K (GW1NR-9) icin goruntu isleme ve CNN kaynak butcesi.
%
%   sonuc = fizibilite_hesabi()            % varsayilanlar: 50 MHz, %50 verim
%   sonuc = fizibilite_hesabi(f_clk_mhz, verim)
%
%   f_clk_mhz : hesaplama blogunun saat frekansi (MHz). Kart 27 MHz kristal
%               kullanir; PLL ile yukseltilebilir. Gercek ust sinir, tasarim
%               sentezlendikten sonra zamanlama raporundan okunmalidir.
%   verim     : carpicilarin ortalama doluluk orani (0-1). Bellek bekleme,
%               boru hatti dolma vb. nedeniyle 1'den kucuktur.
%
%   Kart verileri (Sipeed Tang Nano 9K wiki / datasheet):
%     LUT4 8640, FF 6480, BSRAM 26 blok x 18 Kbit = 468 Kbit,
%     SSRAM 17280 bit, 18x18 carpici 20 adet, PSRAM 64 Mbit, PLL 2.
%
%   MATLAB ve GNU Octave ile ayni sekilde calisir.

if nargin < 1, f_clk_mhz = 50; end
if nargin < 2, verim = 0.5; end

kart.lut   = 8640;
kart.ff    = 6480;
kart.bsram_blok = 26;
kart.bsram_bit  = 26 * 18 * 1024;      % 479232 bit (~468 Kbit)
kart.mult  = 20;
kart.psram_bit  = 64 * 1024 * 1024;

f_clk = f_clk_mhz * 1e6;

fprintf('\n=== Tang Nano 9K fizibilite hesabi ===\n');
fprintf('Varsayimlar: hesap saati %.0f MHz, carpici verimi %%%.0f, 8 bit gri piksel, int8 agirliklar\n\n', ...
        f_clk_mhz, verim * 100);

% ------------------------------------------------------------------
% 1) Piksel hizi, kare tamponu ve satir tamponu
% ------------------------------------------------------------------
coz = [160 120; 320 240; 640 480];
fps_list = [30 60];

fprintf('1) Cozunurluk bazli bellek ve hiz\n');
fprintf('%-9s %4s %12s %16s %14s %16s\n', 'Cozunurl.', 'FPS', 'Piksel/s (M)', 'Kare tamponu', 'BSRAM''e sigar?', '3x3 satir tamp.');
for i = 1:size(coz, 1)
    W = coz(i, 1); H = coz(i, 2);
    kare_bit = W * H * 8;
    satir_blok = 2 * ceil(W * 8 / (18 * 1024));          % 3x3 filtre icin 2 satir
    for fps = fps_list
        piks = W * H * fps;
        sigar = 'HAYIR';
        if kare_bit <= kart.bsram_bit, sigar = 'EVET'; end
        fprintf('%4dx%-4d %4d %12.2f %10.0f Kbit %14s %10d blok\n', W, H, fps, piks / 1e6, ...
                kare_bit / 1024, sigar, satir_blok);
    end
end
fprintf('   Not: tum cozunurlukler icin piksel hizi hesap saatinin altinda (piksel basina 1 cevrim yeterli).\n');
fprintf('   Kare tamponu yalnizca 160x120''de BSRAM''e sigar; daha buyugu icin PSRAM (%d Mbit) gerekir.\n\n', ...
        kart.psram_bit / 1024 / 1024);

% ------------------------------------------------------------------
% 2) Kamera yokken UART ile goruntu besleme (HIL) hizi
% ------------------------------------------------------------------
baud = [115200 1e6 3e6];
fprintf('2) UART ile PC''den FPGA''ya goruntu besleme (8N1: bayt basina 10 bit)\n');
fprintf('%-10s', 'Baud');
for i = 1:size(coz, 1), fprintf('%14s', sprintf('%dx%d fps', coz(i, 1), coz(i, 2))); end
fprintf('\n');
for b = baud
    fprintf('%-10d', b);
    for i = 1:size(coz, 1)
        fprintf('%14.2f', (b / 10) / (coz(i, 1) * coz(i, 2)));
    end
    fprintf('\n');
end
fprintf('   Not: kartin USB-UART koprusunun destekledigi en yuksek baud hizi denenerek olculmelidir.\n\n');

% ------------------------------------------------------------------
% 3) Ornek CNN modelleri: islem (MAC), parametre ve aktivasyon bellegi
% ------------------------------------------------------------------
mac_s = kart.mult * f_clk * verim;   % saniyedeki etkin carpma-toplama
fprintf('3) CNN butcesi: %d carpici x %.0f MHz x %%%.0f = %.0f milyon MAC/s\n', ...
        kart.mult, f_clk_mhz, verim * 100, mac_s / 1e6);

modeller = ornek_modeller();
fprintf('%-28s %10s %12s %14s %14s %10s\n', 'Model', 'MAC (M)', 'Agirlik (KB)', 'Maks. akt.(KB)', 'BSRAM''e sigar?', 'Maks. FPS');
sonuc = struct('ad', {}, 'mac', {}, 'param', {}, 'akt', {}, 'fps', {}, 'sigar', {});
for k = 1:numel(modeller)
    [mac, param, akt] = model_maliyeti(modeller{k});
    bellek_bit = (param + akt) * 8;
    sigar = bellek_bit <= kart.bsram_bit;
    fps_max = mac_s / mac;
    etiket = 'HAYIR';
    if sigar, etiket = 'EVET'; end
    fprintf('%-28s %10.2f %12.1f %14.1f %14s %10.1f\n', modeller{k}.ad, mac / 1e6, ...
            param / 1024, akt / 1024, etiket, fps_max);
    sonuc(k).ad = modeller{k}.ad;
    sonuc(k).mac = mac;
    sonuc(k).param = param;
    sonuc(k).akt = akt;
    sonuc(k).fps = fps_max;
    sonuc(k).sigar = sigar;
end
fprintf('   "BSRAM''e sigar?": int8 agirliklar + ayni anda tutulmasi gereken en buyuk giris+cikis aktivasyonu <= %d Kbit\n', ...
        round(kart.bsram_bit / 1024));
fprintf('   Not: BSRAM''in bir kismi satir tamponu, FIFO vb. icin de gerekir; pratikte yaklasik yarisi kullanilabilir.\n\n');
end

% ======================================================================
function m = ornek_modeller()
% Her katman: {tur, H, W, Cin, Cout, K}  (tur: 'conv' 'pool' 'fc')
% conv: KxK, 'same' dolgu, adim 1. pool: 2x2 max. fc: tam bagli.
m = {};

m{end+1} = struct('ad', 'A) Mikro CNN 32x32 (ROI)', 'katman', {{ ...
    {'conv', 32, 32,  1,  8, 3}, {'pool', 32, 32,  8,  8, 2}, ...
    {'conv', 16, 16,  8, 16, 3}, {'pool', 16, 16, 16, 16, 2}, ...
    {'conv',  8,  8, 16, 32, 3}, {'pool',  8,  8, 32, 32, 2}, ...
    {'fc',    1,  1, 512, 2, 1} }});

m{end+1} = struct('ad', 'B) Kucuk CNN 64x64 (ROI)', 'katman', {{ ...
    {'conv', 64, 64,  1,  8, 3}, {'pool', 64, 64,  8,  8, 2}, ...
    {'conv', 32, 32,  8, 16, 3}, {'pool', 32, 32, 16, 16, 2}, ...
    {'conv', 16, 16, 16, 32, 3}, {'pool', 16, 16, 32, 32, 2}, ...
    {'conv',  8,  8, 32, 32, 3}, {'pool',  8,  8, 32, 32, 2}, ...
    {'fc',    1,  1, 512, 4, 1} }});

m{end+1} = struct('ad', 'C) Tam kare 160x120 dedektor', 'katman', {{ ...
    {'conv', 120, 160,  1, 16, 3}, {'pool', 120, 160, 16, 16, 2}, ...
    {'conv',  60,  80, 16, 32, 3}, {'pool',  60,  80, 32, 32, 2}, ...
    {'conv',  30,  40, 32, 64, 3}, {'pool',  30,  40, 64, 64, 2}, ...
    {'conv',  15,  20, 64, 64, 3}, ...
    {'conv',  15,  20, 64,  6, 1} }});
end

% ======================================================================
function [mac, param, akt_max] = model_maliyeti(model)
% mac     : toplam carpma-toplama sayisi
% param   : agirlik + bias sayisi (int8 -> bayt)
% akt_max : ayni anda tutulmasi gereken en buyuk (giris + cikis) aktivasyon (bayt)
mac = 0; param = 0; akt_max = 0;
for i = 1:numel(model.katman)
    L = model.katman{i};
    tur = L{1}; H = L{2}; W = L{3}; Cin = L{4}; Cout = L{5}; K = L{6};
    switch tur
        case 'conv'
            mac = mac + H * W * Cout * Cin * K * K;
            param = param + Cout * Cin * K * K + Cout;
            akt = H * W * Cin + H * W * Cout;
        case 'pool'
            akt = H * W * Cin + (H / 2) * (W / 2) * Cout;
        case 'fc'
            mac = mac + Cin * Cout;
            param = param + Cin * Cout + Cout;
            akt = Cin + Cout;
        otherwise
            error('Bilinmeyen katman turu: %s', tur);
    end
    akt_max = max(akt_max, akt);
end
end
