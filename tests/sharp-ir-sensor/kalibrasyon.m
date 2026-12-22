function kal = kalibrasyon(klasor, cizim)
%KALIBRASYON  Sharp GP2Y0A41SK0F icin ADC -> mesafe kalibrasyonu.
%
%   kal = kalibrasyon('kalibrasyon_kayitlari')
%   kal = kalibrasyon(klasor, false)          % grafik cizmeden
%
%   Klasorde, sabit ve bilinen mesafelerde alinmis kayitlar bulunmalidir:
%       mesafe_04cm.csv, mesafe_06cm.csv, ..., mesafe_30cm.csv
%   Her dosya sharp_ir_kayit.ino ciktisidir (en az t_ms,adc sutunlari).
%   Ondalikli mesafe icin ornek ad: mesafe_12.5cm.csv
%
%   Model (Sharp analog sensorler icin yaygin kullanilan):
%       adc = K / (d + D0) + C          d: cm
%   Ters cevirince:
%       d = K / (adc - C) - D0
%
%   Cikti:
%     - Komut penceresinde nokta nokta tablo ve uydurma hatasi
%     - kal yapisi (K, C, D0, gecerli ADC araligi, tablo)
%     - <klasor>/kalibrasyon_sonuc.h : Arduino'ya kopyalanacak sabitler
%     - <klasor>/kalibrasyon.png      : grafik (cizim = true ise)

if nargin < 2, cizim = true; end

dosyalar = dir(fullfile(klasor, 'mesafe_*cm.csv'));
if numel(dosyalar) < 3
    error('En az 3 kayit gerekli (mesafe_XXcm.csv), bulunan: %d', numel(dosyalar));
end

n = numel(dosyalar);
d = zeros(n, 1); adc_ort = zeros(n, 1); adc_std = zeros(n, 1);
for i = 1:n
    ad = dosyalar(i).name;
    d(i) = sscanf(ad, 'mesafe_%fcm.csv');
    T = dlmread(fullfile(klasor, ad), ',', 1, 0);
    t = (T(:, 1) - T(1, 1)) / 1000;
    ham = T(:, 2);
    y = ir_filtre_matlab(ham, 2);
    kararli = t >= 1.0;                    % ilk 1 s: filtre oturuyor
    if nnz(kararli) < 50
        error('%s cok kisa: en az ~2 s kayit gerekli.', ad);
    end
    adc_ort(i) = median(y(kararli));
    adc_std(i) = std(ham(kararli));
end
[d, s] = sort(d);
adc_ort = adc_ort(s); adc_std = adc_std(s);

% ---------------- Model uydurma ----------------
% D0 icin izgara arama, her D0'da K ve C dogrusal en kucuk kareler ile bulunur
en_iyi = struct('sse', Inf);
for D0 = -1:0.005:3
    u = 1 ./ (d + D0);
    A = [u, ones(n, 1)];
    p = A \ adc_ort;
    sse = sum((A * p - adc_ort).^2);
    if sse < en_iyi.sse
        en_iyi = struct('sse', sse, 'K', p(1), 'C', p(2), 'D0', D0);
    end
end
K = en_iyi.K; C = en_iyi.C; D0 = en_iyi.D0;

d_tahmin = K ./ (adc_ort - C) - D0;
hata_cm  = d_tahmin - d;
duyarlilik = K ./ (adc_ort - C).^2;        % |dd/dadc| (cm / ADC birimi)
gurultu_cm = adc_std .* duyarlilik;        % ham gurultunun mesafeye yansimasi

fprintf('\nModel: adc = %.2f / (d + %.3f) + %.2f\n', K, D0, C);
fprintf('Ters: d[cm] = %.2f / (adc - %.2f) - %.3f\n\n', K, C, D0);
fprintf('%8s %10s %10s %12s %12s %12s\n', 'd (cm)', 'ADC', 'ham std', 'tahmin (cm)', 'hata (cm)', 'gurultu (cm)');
for i = 1:n
    fprintf('%8.1f %10.1f %10.2f %12.2f %12.2f %12.2f\n', d(i), adc_ort(i), adc_std(i), d_tahmin(i), hata_cm(i), gurultu_cm(i));
end
fprintf('\nUydurma hatasi: RMS %.2f cm, en buyuk %.2f cm\n', sqrt(mean(hata_cm.^2)), max(abs(hata_cm)));

% Gecerli aralik: en yakin ve en uzak kalibrasyon noktasi
adc_maks = round(K / (min(d) + D0) + C);   % en yakin nokta (cok yakini ayirt edemeyiz)
adc_min  = round(K / (max(d) + D0) + C);   % en uzak nokta; alti "menzil disi"
fprintf('Gecerli ADC araligi: %d .. %d  (%.0f - %.0f cm)\n', adc_min, adc_maks, min(d), max(d));
if any(diff(adc_ort) >= 0)
    fprintf('UYARI: ADC mesafeyle birlikte hep azalmali; azalmayan nokta var. 4 cm alti veya hatali kayit olabilir.\n');
end

% ---------------- Arduino basligi ----------------
h = fopen(fullfile(klasor, 'kalibrasyon_sonuc.h'), 'w');
fprintf(h, '/* kalibrasyon.m tarafindan uretildi. Model: d[cm] = K / (adc - C) - D0 */\n');
fprintf(h, '#ifndef KALIBRASYON_SONUC_H\n#define KALIBRASYON_SONUC_H\n');
fprintf(h, '#define KAL_K      %.4ff\n', K);
fprintf(h, '#define KAL_C      %.4ff\n', C);
fprintf(h, '#define KAL_D0     %.4ff\n', D0);
fprintf(h, '#define KAL_ADC_MIN %d   /* altinda: menzil disi (uzak/hedef yok) */\n', adc_min);
fprintf(h, '#define KAL_ADC_MAX %d   /* ustunde: cok yakin, mesafe belirsiz */\n', adc_maks);
fprintf(h, '#endif\n');
fclose(h);
fprintf('Arduino sabitleri yazildi: %s\n', fullfile(klasor, 'kalibrasyon_sonuc.h'));

% ---------------- Grafik ----------------
if cizim
    f = figure('Name', 'Sharp IR kalibrasyon', 'Position', [100 100 900 650]);
    subplot(2, 1, 1);
    dd = linspace(min(d), max(d), 200);
    plot(dd, K ./ (dd + D0) + C, 'b', 'LineWidth', 1.5); hold on;
    eb = errorbar(d, adc_ort, adc_std, 'ro');
    set(eb, 'LineWidth', 1.2);
    grid on; xlabel('Mesafe (cm)'); ylabel('ADC');
    title(sprintf('adc = %.1f / (d + %.2f) + %.1f', K, D0, C));
    legend('Model', 'Olcum (+/- ham std)', 'Location', 'northeast');
    subplot(2, 1, 2);
    bar(d, hata_cm); hold on;
    plot(d, gurultu_cm, 'k^-', 'LineWidth', 1.2);
    grid on; xlabel('Mesafe (cm)'); ylabel('cm');
    title('Cubuk: model hatasi  -  ucgen: ham gurultunun mesafeye yansimasi');
    print(f, fullfile(klasor, 'kalibrasyon.png'), '-dpng', '-r110');
end

kal = struct('K', K, 'C', C, 'D0', D0, 'adc_min', adc_min, 'adc_maks', adc_maks, ...
             'd', d, 'adc', adc_ort, 'adc_std', adc_std, 'hata_cm', hata_cm, 'gurultu_cm', gurultu_cm);
end
