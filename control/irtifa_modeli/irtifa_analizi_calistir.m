%IRTIFA_ANALIZI_CALISTIR  Tum irtifa/gecikme analizini tek seferde calistirir.
%   Parametreleri degistirmek icin: irtifa_parametreleri.m
p = irtifa_parametreleri();

% 1) Frekans analizi: her filtrenin faz payina etkisi ve izin verdigi en hizli dongu
fa = irtifa_frekans_analizi(p, true);

% 2) Zaman benzetimi: onerilen filtrenin sinirinda (wc = 4,4 rad/s), uc kat gurultu
s1 = irtifa_simulasyonu(p, 4.4, 3, true);

% 3) Zaman benzetimi: hizli dongu (wc = 14 rad/s) -> guclu filtreler kararsizlasir
s2 = irtifa_simulasyonu(p, 14, 1, true);
