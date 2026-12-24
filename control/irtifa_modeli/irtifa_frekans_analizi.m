function sonuc = irtifa_frekans_analizi(p, cizim)
%IRTIFA_FREKANS_ANALIZI  Sensor + filtre gecikmesinin irtifa dongusunun faz payina etkisi.
%
%   sonuc = irtifa_frekans_analizi()                 % varsayilan parametreler
%   sonuc = irtifa_frekans_analizi(p, false)
%
%   Model (askida durma noktasi etrafinda dogrusallastirilmis):
%     Drone     :  z(s)/T(s) = 1 / (m s^2)            (T: itki sapmasi, N)
%     Motor     :  T(s)/u(s) = 1 / (tau_m s + 1)
%     Kontrolcu :  C(s) = Kd (s + wz) / (tau_d s + 1),  wz = wc/4
%                  Kd, her secilen gecis frekansinda |L(j wc)| = 1 olacak sekilde secilir
%     Sensor yolu (geri besleme):
%       sensor olcum dongusu + cikis gecikmesi : e^{-s (T_olcum/2 + t_cikis)}
%       Arduino ornekleme (ZOH)                : e^{-s Ts/2}
%       medyan(N)  (dogrusal olmayan; kucuk sinyalde (N-1)/2 ornek gecikme gibi)
%       EMA(alfa)  : alfa / (1 - (1-alfa) z^-1),  z = e^{s Ts}  (tam ayrik ifade)
%       kontrol cikisi ZOH                     : e^{-s Ts/2}
%
%   Hesaplananlar (her filtre icin):
%     - Sensor yolunun gecikmesi (dusuk frekansta grup gecikmesi), ms
%     - Belirli bir gecis frekansinda faz payi
%     - Faz payi >= 45 derece kalacak sekilde ulasilabilecek en yuksek gecis frekansi
%
%   Ek toolbox gerekmez (MATLAB ve Octave).

if nargin < 1 || isempty(p), p = irtifa_parametreleri(); end
if nargin < 2, cizim = true; end

wc_list = linspace(2, 40, 381);       % rad/s
PM_HEDEF = 45;
nf = size(p.filtreler, 1);

fprintf('\n=== Irtifa dongusu: sensor/filtre gecikmesinin faz payina etkisi ===\n');
fprintf('Kutle %.2f kg, motor zaman sabiti %.0f ms, Ts = %.0f ms\n\n', p.m, p.tau_m * 1000, p.Ts * 1000);

PM = zeros(nf, numel(wc_list));
gecikme_ms = zeros(nf, 1);
wc_maks = zeros(nf, 1);
for f = 1:nf
    N = p.filtreler{f, 2}; a = p.filtreler{f, 3};
    % Dusuk frekansta sensor yolunun faz egiminden gecikme
    w0 = 0.5;
    H0 = sensor_yolu(1j * w0, p, N, a);
    gecikme_ms(f) = -angle(H0) / w0 * 1000;
    for i = 1:numel(wc_list)
        PM(f, i) = faz_payi(wc_list(i), p, N, a);
    end
    % Faz payinin 45 derecenin altina ilk dustugu noktadan onceki gecis frekansi
    ilk_kotu = find(PM(f, :) < PM_HEDEF, 1);
    if isempty(ilk_kotu)
        wc_maks(f) = wc_list(end);
    elseif ilk_kotu == 1
        wc_maks(f) = NaN;
    else
        wc_maks(f) = wc_list(ilk_kotu - 1);
    end
end

wc_ref = 8;   % ornek tasarim: ~1,3 Hz bant genisligi
fprintf('%-22s %14s %18s %26s\n', 'Filtre', 'Gecikme (ms)', sprintf('PM @ %d rad/s', wc_ref), 'Maks. wc (PM>=45) rad/s');
for f = 1:nf
    N = p.filtreler{f, 2}; a = p.filtreler{f, 3};
    fprintf('%-22s %14.1f %14.1f der %20.1f (%.2f Hz)\n', p.filtreler{f, 1}, gecikme_ms(f), ...
            faz_payi(wc_ref, p, N, a), wc_maks(f), wc_maks(f) / (2 * pi));
end
fprintf('Not: "Gecikme" yalnizca sensor yolu (sensor + filtre + ornekleme); motor gecikmesi ayrica %.0f ms.\n', p.tau_m * 1000);

if cizim
    f1 = figure('Name', 'Faz payi', 'Position', [100 100 900 500]);
    renk = lines(nf);
    for f = 1:nf
        plot(wc_list, PM(f, :), 'Color', renk(f, :), 'LineWidth', 1.6); hold on;
    end
    plot([wc_list(1) wc_list(end)], [PM_HEDEF PM_HEDEF], 'k--');
    grid on; xlabel('Gecis frekansi w_c (rad/s)  ~ dongu bant genisligi'); ylabel('Faz payi (derece)');
    title('Filtre guclendikce ayni faz payi icin dongu yavaslatilmak zorunda');
    legend([p.filtreler(:, 1); {'45 derece siniri'}], 'Location', 'southwest');
    print(f1, fullfile(fileparts(mfilename('fullpath')), 'faz_payi.png'), '-dpng', '-r110');
end

sonuc.wc = wc_list; sonuc.PM = PM; sonuc.gecikme_ms = gecikme_ms; sonuc.wc_maks = wc_maks;
sonuc.filtreler = p.filtreler(:, 1);
end

% =====================================================================
function H = sensor_yolu(s, p, N, a)
Ts = p.Ts;
H = exp(-s * (p.T_olcum / 2 + p.t_cikis));   % sensorun kendi gecikmesi
H = H .* exp(-s * Ts / 2);                   % Arduino ornekleme
H = H .* exp(-s * Ts * (N - 1) / 2);         % medyan (yaklasik)
if a > 0
    z = exp(s * Ts);
    H = H .* (a ./ (1 - (1 - a) ./ z));      % EMA (tam ayrik)
end
H = H .* exp(-s * Ts / 2);                   % kontrol cikisi ZOH
end

function pm = faz_payi(wc, p, N, a)
% Faz, bilesenlerin acilari tek tek toplanarak (sarmadan, "unwrap" gerekmeden) hesaplanir.
s = 1j * wc;
wz = wc / 4;
G = 1 ./ (p.m * s.^2) ./ (p.tau_m * s + 1);
C0 = (s + wz) ./ (p.tau_d * s + 1);           % Kd = 1 icin
H = sensor_yolu(s, p, N, a);
Kd = 1 / abs(C0 * G * H);                      % |L(j wc)| = 1 olacak sekilde
faz = -pi ...                                  % 1/(m s^2)
      - atan(p.tau_m * wc) ...                 % motor
      + atan(wc / wz) - atan(p.tau_d * wc) ... % PD + turev filtresi
      + sensor_fazi(wc, p, N, a);              % sensor yolu
pm = 180 + faz * 180 / pi;
end

function ph = sensor_fazi(w, p, N, a)
% Sensor yolunun fazi (radyan, surekli): gecikmeler dogrusal, EMA acisi (-90, 0) araliginda
Ts = p.Ts;
ph = -w * (p.T_olcum / 2 + p.t_cikis + Ts / 2 + Ts * (N - 1) / 2 + Ts / 2);
if a > 0
    ph = ph + angle(a ./ (1 - (1 - a) * exp(-1j * w * Ts)));
end
end
