function p = irtifa_parametreleri()
%IRTIFA_PARAMETRELERI  Irtifa modeli ve sensor yolu icin parametreler.
%
%   p = irtifa_parametreleri()
%
%   !!! [VARSAYIM] ile isaretli degerler gercek drone olculmeden/secilmeden
%   konmus tipik degerlerdir. Arda'dan gelen degerlerle degistirilmelidir.

% ---------------- Drone (irtifa ekseni) ----------------
p.m        = 1.2;     % [VARSAYIM] toplam kutle, kg (450 sinifi quadcopter)
p.tau_m    = 0.05;    % [VARSAYIM] motor+pervane itki zaman sabiti, s
p.g        = 9.81;

% ---------------- Sensor (Sharp GP2Y0A41SK0F) ----------------
p.T_olcum  = 0.0165;  % sensorun olcum dongusu, s (datasheet)
p.t_cikis  = 0.005;   % olcumden sonra cikisin guncellenmesi icin en fazla sure, s (datasheet)
p.gurultu_cm = 0.3;   % [VARSAYIM] sabit hedefte olcum gurultusu (std), cm
p.sicrama_orani = 0.02;   % [VARSAYIM] sivri sicrama olasiligi (ornek basina)
p.sicrama_cm    = 3;      % [VARSAYIM] sicrama genligi, cm

% ---------------- Dijital kontrol ----------------
p.Ts       = 0.010;   % sensor okuma + filtre + kontrolcu periyodu, s (Arduino kodu ile ayni)
p.tau_d    = 0.01;    % turev teriminin alcak geciren filtresi, s

% ---------------- Filtre adaylari ----------------
% ad, medyan pencere boyu N, EMA alfa (0 = EMA yok)
p.filtreler = { ...
    'Filtre yok',            1, 0; ...
    'Medyan(3)',             3, 0; ...
    'EMA(1/4)',              1, 1/4; ...
    'Medyan(3)+EMA(1/4)',    3, 1/4; ...   % su an onerilen (ir_filtre.h)
    'Medyan(5)+EMA(1/8)',    5, 1/8};
end
