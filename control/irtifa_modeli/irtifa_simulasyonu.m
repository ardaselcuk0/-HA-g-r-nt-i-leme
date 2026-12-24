function sonuc = irtifa_simulasyonu(p, wc, gurultu_carpani, cizim)
%IRTIFA_SIMULASYONU  Irtifa dongusunun zaman domeni benzetimi (sensor, filtre, PD, motor).
%
%   sonuc = irtifa_simulasyonu()                    % wc = 4.4 rad/s, gurultu x1
%   sonuc = irtifa_simulasyonu(p, 6, 3, true)       % daha hizli dongu, 3 kat gurultu
%
%   Butun filtre adaylari AYNI kontrolcuyle denenir; boylece fark yalnizca
%   filtreden gelir. Kontrolcu, sensor yolu yokmus gibi wc gecis frekansina gore
%   tasarlanir (wz = wc/4).
%
%   Benzetimde (frekans analizinden farkli olarak) gercek davranislar vardir:
%     - Sensor her 16,5 ms'de bir olcer, sonuc 5 ms sonra cikisa yansir
%     - Arduino 10 ms'de bir okur (ayni olcumu iki kez okuyabilir)
%     - Medyan gercekten (dogrusal olmayan haliyle) uygulanir
%     - Olcume gurultu + seyrek sivri sicramalar eklenir
%
%   Senaryo: drone 10 cm'de asili; 0,5 s'de hedef 20 cm'ye cikar.
%   Olculenler: asim, yerlesme suresi, son 2 s'deki gurultu kaynakli irtifa
%   salinimi (RMS) ve motor komutundaki titresim (std).

if nargin < 1 || isempty(p), p = irtifa_parametreleri(); end
if nargin < 2 || isempty(wc), wc = 4.4; end
if nargin < 3 || isempty(gurultu_carpani), gurultu_carpani = 1; end
if nargin < 4, cizim = true; end

dt = 0.0005; T_son = 5; t = (0:dt:T_son)';
r0 = 0.10; r1 = 0.20; t_basamak = 0.5;

% Kontrolcu (sensor yolu ihmal edilerek tasarlanir; tum filtreler icin ayni)
wz = wc / 4;
s = 1j * wc;
G = 1 / (p.m * s^2) / (p.tau_m * s + 1);
C0 = (s + wz) / (p.tau_d * s + 1);
Kd = 1 / abs(C0 * G);

nf = size(p.filtreler, 1);
tablo = zeros(nf, 4);
z_kayit = zeros(numel(t), nf);
u_kayit = zeros(numel(t), nf);

fprintf('\n=== Zaman benzetimi: wc = %.1f rad/s, gurultu x%g ===\n', wc, gurultu_carpani);
fprintf('%-22s %10s %14s %16s %18s\n', 'Filtre', 'Asim (%)', 'Yerlesme (s)', 'Irtifa RMS (mm)', 'Motor komutu std (N)');

for f = 1:nf
    N = p.filtreler{f, 2}; a = p.filtreler{f, 3};
    rand('seed', 5); randn('seed', 5); %#ok<RAND> % her filtre ayni gurultuyu gorur

    z = r0; v = 0; Tm = 0; u = 0;          % durum (sapmalar; askida itki dengelenmis)
    sens_cikis = r0;                        % sensorun cikisindaki deger
    bekleyen_deger = r0; bekleyen_zaman = Inf;
    sonraki_olcum = 0; sonraki_kontrol = 0;
    pencere = repmat(r0, N, 1);
    ema = r0; yf_onceki = r0; d_f = 0;

    for i = 1:numel(t)
        ti = t(i);
        % --- Sensor: her T_olcum'da bir olcum, t_cikis sonra cikisa yansir ---
        if ti >= sonraki_olcum
            g = gurultu_carpani * p.gurultu_cm / 100 * randn();
            if rand() < p.sicrama_orani
                g = g + gurultu_carpani * p.sicrama_cm / 100 * sign(randn());
            end
            bekleyen_deger = z + g;
            bekleyen_zaman = ti + p.t_cikis;
            sonraki_olcum = sonraki_olcum + p.T_olcum;
        end
        if ti >= bekleyen_zaman
            sens_cikis = bekleyen_deger;
            bekleyen_zaman = Inf;
        end
        % --- Arduino: Ts'de bir oku, filtrele, PD hesapla ---
        if ti >= sonraki_kontrol - 1e-12
            pencere = [pencere(2:end); sens_cikis];
            ym = median(pencere);
            if a > 0
                ema = ema + a * (ym - ema);
                yf = ema;
            else
                yf = ym;
            end
            r = r0 + (r1 - r0) * (ti >= t_basamak);
            dy = (yf - yf_onceki) / p.Ts;
            d_f = d_f + p.Ts / (p.tau_d + p.Ts) * (dy - d_f);   % turev filtresi
            yf_onceki = yf;
            u = Kd * (wz * (r - yf) - d_f);                     % turev olcumden (darbe yok)
            sonraki_kontrol = sonraki_kontrol + p.Ts;
        end
        % --- Motor ve drone (Euler) ---
        Tm = Tm + dt * (u - Tm) / p.tau_m;
        v  = v + dt * Tm / p.m;
        z  = z + dt * v;
        z_kayit(i, f) = z;
        u_kayit(i, f) = u;
    end

    % Metrikler
    zs = z_kayit(:, f);
    after = t >= t_basamak;
    asim = max(0, (max(zs(after)) - r1) / (r1 - r0) * 100);
    disi = find(abs(zs - r1) > 0.05 * (r1 - r0) & after);   % %5 bandi disi
    if isempty(disi)
        yerlesme = 0;
    else
        yerlesme = t(disi(end)) - t_basamak;
    end
    son = t >= T_son - 2;
    rms_mm = sqrt(mean((zs(son) - r1).^2)) * 1000;
    u_std = std(u_kayit(son, f));
    if max(abs(zs)) > 1 || ~all(isfinite(zs))
        asim = Inf; yerlesme = Inf; rms_mm = Inf;
    end
    tablo(f, :) = [asim, yerlesme, rms_mm, u_std];
    fprintf('%-22s %10.1f %14.2f %16.2f %18.3f\n', p.filtreler{f, 1}, tablo(f, :));
end
fprintf('(Yerlesme: hedefin %%5 bandina kalici olarak girme suresi. Inf = kararsiz)\n');

if cizim
    fig = figure('Name', 'Irtifa benzetimi', 'Position', [100 100 950 650]);
    renk = lines(nf);
    subplot(2, 1, 1);
    for f = 1:nf
        plot(t, z_kayit(:, f) * 100, 'Color', renk(f, :), 'LineWidth', 1.3); hold on;
    end
    plot([0 t_basamak t_basamak T_son], [r0 r0 r1 r1] * 100, 'k--');
    grid on; ylabel('Irtifa (cm)'); ylim([0 35]);
    title(sprintf('Ayni PD kontrolcu (w_c = %.1f rad/s), gurultu x%g', wc, gurultu_carpani));
    legend([p.filtreler(:, 1); {'Hedef'}], 'Location', 'southeast');
    subplot(2, 1, 2);
    for f = 1:nf
        plot(t, u_kayit(:, f), 'Color', renk(f, :)); hold on;
    end
    grid on; xlabel('Zaman (s)'); ylabel('Itki komutu sapmasi (N)'); ylim([-30 30]);
    title('Motor komutu: gurultu filtrelenmezse motorlara titresim olarak gider');
    ad = sprintf('irtifa_benzetim_wc%03d_g%d.png', round(wc * 10), round(gurultu_carpani));
    print(fig, fullfile(fileparts(mfilename('fullpath')), ad), '-dpng', '-r110');
end

sonuc.tablo = tablo;
sonuc.sutunlar = {'asim_yuzde', 'yerlesme_s', 'irtifa_rms_mm', 'u_std_N'};
sonuc.filtreler = p.filtreler(:, 1);
sonuc.t = t; sonuc.z = z_kayit; sonuc.u = u_kayit; sonuc.Kd = Kd; sonuc.wz = wz;
end
