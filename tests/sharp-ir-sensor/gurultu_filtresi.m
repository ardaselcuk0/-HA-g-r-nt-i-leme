function sonuc = gurultu_filtresi(dosya)
%GURULTU_FILTRESI  Sharp GP2Y0A41SK0F ham kaydi icin gurultu filtresi tasarimi.
%
%   sonuc = gurultu_filtresi()                         % hareket_5_25cm.csv
%   sonuc = gurultu_filtresi('baska_kayit.csv')
%
%   Filtre iki asamalidir ve ikisi de nedenseldir (yalnizca gecmis ornekleri
%   kullanir), yani Arduino'da ya da FPGA'da gercek zamanli calisabilir:
%
%     1) Hareketli medyan (N ornek): tek tuk sivri sicramalari (spike) siler.
%     2) Ustel ortalama (EMA), alfa = 1/2^k:  y = y + (x - y) / 2^k
%        Bolme yerine bit kaydirma ile yapilir, kayan nokta gerekmez.
%
%   Betik tum aday (N, k) ikililerini dener ve her biri icin sunlari olcer:
%     - Bos sahnedeki gurultu (sensorun onu bos, 0-30 s)
%     - Hedef sabitken gurultu (41,5-46,5 s)
%     - Filtrenin ekledigi gecikme (hareketli bolumde, gecikmesiz bir
%       referansa gore capraz korelasyonla)
%   Sonra onerilen filtreyi cizer ve grafigi gurultu_filtresi.png olarak kaydeder.
%
%   MATLAB ve GNU Octave'da ek toolbox olmadan calisir.

if nargin < 1, dosya = 'hareket_5_25cm.csv'; end

% ---------------- Veri ----------------
T   = dlmread(dosya, ',', 1, 0);        % baslik satirini atla: t_ms,adc
t   = (T(:, 1) - T(1, 1)) / 1000;      % s
adc = T(:, 2);
Ts  = 0.010;                           % nominal ornekleme suresi (10 ms)
dt  = diff(T(:, 1));
fprintf('Kayit: %d ornek, %.1f s, ornekleme araligi %d-%d ms (ortalama %.2f ms)\n', ...
        numel(adc), t(end), min(dt), max(dt), mean(dt));

bos   = t >= 0    & t < 30;            % sensorun onu bos
sabit = t >= 41.5 & t < 46.5;          % hedef sabit (~1,65 V)
hrkt  = t >= 32   & t < 92;            % hareketli bolum

% Gecikme olcumu icin gecikmesiz (nedensel olmayan) referans
ref = ileri_geri_ema(merkez_medyan(adc, 5), 1/4);

% ---------------- Aday filtreler ----------------
N_list = [1 3 5 7];                    % medyan pencere boyu (1 = medyan yok)
k_list = [0 1 2 3 4];                  % alfa = 1/2^k (0 = EMA yok)

fprintf('\n%4s %4s %8s | %10s %10s | %10s %10s | %9s\n', 'N', 'k', 'fc(Hz)', ...
        'bos std', 'bos p-p', 'sabit std', 'sabit p-p', 'gecikme');
fprintf('%s\n', repmat('-', 1, 80));
satir = 0;
tablo = zeros(numel(N_list) * numel(k_list), 8);
for N = N_list
    for k = k_list
        y = ema_kaydirma(nedensel_medyan(adc, N), k);
        gec = gecikme_olc(y(hrkt), ref(hrkt), 30) * Ts * 1000;
        fc = kesim_frekansi(k, Ts);
        satir = satir + 1;
        tablo(satir, :) = [N, k, fc, std(y(bos)), aralik(y(bos)), ...
                           std(y(sabit)), aralik(y(sabit)), gec];
        fprintf('%4d %4d %8.2f | %10.2f %10.1f | %10.2f %10.1f | %6.0f ms\n', tablo(satir, :));
    end
end
fprintf('(Degerler ADC birimi: 1 birim = 5/1023 V = 4,9 mV)\n');

% ---------------- Onerilen filtre ----------------
N_oneri = 3; k_oneri = 2;
y_oneri = ema_kaydirma(nedensel_medyan(adc, N_oneri), k_oneri);
r = tablo(tablo(:, 1) == N_oneri & tablo(:, 2) == k_oneri, :);
r0 = tablo(tablo(:, 1) == 1 & tablo(:, 2) == 0, :);
fprintf('\nOnerilen: medyan N = %d + EMA alfa = 1/%d (fc ~ %.1f Hz)\n', N_oneri, 2^k_oneri, r(3));
fprintf('  Bos sahne gurultusu : %.2f -> %.2f ADC (%%%.0f azalma)\n', r0(4), r(4), 100 * (1 - r(4) / r0(4)));
fprintf('  Sabit hedef gurultu : %.2f -> %.2f ADC (%%%.0f azalma)\n', r0(6), r(6), 100 * (1 - r(6) / r0(6)));
fprintf('  Eklenen gecikme     : ~%.0f ms\n', r(8));

% ---------------- Grafik ----------------
V  = adc * 5 / 1023;
Vy = y_oneri * 5 / 1023;
f = figure('Name', 'Sharp IR gurultu filtresi', 'Position', [100 100 1000 750]);
subplot(3, 1, 1);
plot(t, V, 'Color', [0.7 0.7 0.7]); hold on;
plot(t, Vy, 'b', 'LineWidth', 1.2);
grid on; xlabel('Zaman (s)'); ylabel('Gerilim (V)');
title(sprintf('Tum kayit - gri: ham, mavi: medyan(%d) + EMA(1/%d)', N_oneri, 2^k_oneri));
legend('Ham', 'Filtreli', 'Location', 'northeast');

subplot(3, 1, 2);
m = (t >= 41) & (t < 47);
plot(t(m), V(m), 'Color', [0.6 0.6 0.6]); hold on;
plot(t(m), Vy(m), 'b', 'LineWidth', 1.5);
grid on; xlabel('Zaman (s)'); ylabel('Gerilim (V)');
title('Hedef sabitken (yakin plan)');

subplot(3, 1, 3);
m = (t >= 34.3) & (t < 36.3);
plot(t(m), V(m), 'Color', [0.6 0.6 0.6]); hold on;
plot(t(m), Vy(m), 'b', 'LineWidth', 1.5);
grid on; xlabel('Zaman (s)'); ylabel('Gerilim (V)');
title(sprintf('Hizli hareket (yakin plan): filtre gecikmesi yaklasik %.0f ms', r(8)));

klasor = fileparts(mfilename('fullpath'));
print(f, fullfile(klasor, 'gurultu_filtresi.png'), '-dpng', '-r110');
fprintf('Grafik kaydedildi: gurultu_filtresi.png\n');

sonuc.tablo = tablo;
sonuc.tablo_sutunlari = {'N', 'k', 'fc_Hz', 'bos_std', 'bos_pp', 'sabit_std', 'sabit_pp', 'gecikme_ms'};
sonuc.t = t;
sonuc.ham = adc;
sonuc.filtreli = y_oneri;
end

% =====================================================================
function y = nedensel_medyan(x, N)
% Son N ornegin medyani (gecmise bakar). N = 1 ise filtre yok.
% Baslangicta pencere ilk ornekle doldurulur; boylece pencere hep N
% elemanlidir ve sonuc hep tamsayidir (ir_filtre.h ile ayni davranis).
y = x;
if N <= 1, return; end
xp = [repmat(x(1), N - 1, 1); x(:)];
for i = 1:numel(x)
    y(i) = median(xp(i:i + N - 1));
end
end

function y = merkez_medyan(x, N)
% Ortalanmis medyan (yalnizca referans icin, gercek zamanli degil)
y = x;
h = floor(N / 2);
for i = 1:numel(x)
    a = max(1, i - h); b = min(numel(x), i + h);
    y(i) = median(x(a:b));
end
end

function y = ema_kaydirma(x, k)
% Tamsayi aritmetigiyle EMA: ic durum 8 kesir bitli (x * 256).
% acc = acc + (x*256 - acc) / 2^k   (bolme = aritmetik saga kaydirma)
% Arduino/FPGA'daki tamsayi gerceklemeyle ayni sonucu verir.
if k == 0
    y = x;
    return;
end
y = zeros(size(x));
acc = x(1) * 256;
for i = 1:numel(x)
    acc = acc + floor((x(i) * 256 - acc) / 2^k);
    y(i) = acc / 256;
end
end

function y = ileri_geri_ema(x, a)
% Ileri + geri EMA: faz gecikmesi sifir (yalnizca referans icin)
y = x;
for i = 2:numel(x), y(i) = y(i - 1) + a * (x(i) - y(i - 1)); end
for i = numel(x) - 1:-1:1, y(i) = y(i + 1) + a * (y(i) - y(i + 1)); end
end

function L = gecikme_olc(y, ref, maxlag)
% y'nin ref'e gore kac ornek geride oldugunu capraz korelasyonla bulur
y = y - mean(y); ref = ref - mean(ref);
c = zeros(1, maxlag + 1);
for L = 0:maxlag
    c(L + 1) = sum(y(1 + L:end) .* ref(1:end - L));
end
[~, i] = max(c);
L = i - 1;
end

function fc = kesim_frekansi(k, Ts)
% alfa = 1/2^k olan EMA'nin -3 dB kesim frekansi (yaklasik)
if k == 0
    fc = Inf;
else
    a = 1 / 2^k;
    fc = -log(1 - a) / (2 * pi * Ts);
end
end

function r = aralik(x)
r = max(x) - min(x);
end
