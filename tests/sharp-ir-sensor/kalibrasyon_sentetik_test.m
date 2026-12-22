function ok = kalibrasyon_sentetik_test()
%KALIBRASYON_SENTETIK_TEST  kalibrasyon.m kodunu yapay veriyle dogrular.
%
%   ok = kalibrasyon_sentetik_test()
%
%   UYARI: Buradaki egri gercek sensor egrisi DEGILDIR. Yalnizca kodun
%   bilinen parametreleri geri bulup bulamadigini test etmek icin uydurulmustur.
%   Gercek kalibrasyon, sensorle alinan kayitlarla yapilmalidir.

K0 = 2600; C0 = 20; D00 = 0.4;          % uydurma "gercek" parametreler
mesafeler = 4:2:30;
klasor = fullfile(tempdir, 'ir_kal_sentetik');
if ~exist(klasor, 'dir'), mkdir(klasor); end
delete(fullfile(klasor, 'mesafe_*cm.csv'));

rand('seed', 3); randn('seed', 3); %#ok<RAND>
for d = mesafeler
    n = 500;                                         % 5 s, 10 ms
    t = (0:n - 1)' * 10 + 1000;
    adc = K0 / (d + D00) + C0 + 2 * randn(n, 1);     % gurultu
    sicrama = rand(n, 1) < 0.02;                     % seyrek sicramalar
    adc(sicrama) = adc(sicrama) + 40 * sign(randn(nnz(sicrama), 1));
    adc = min(max(round(adc), 0), 1023);
    fid = fopen(fullfile(klasor, sprintf('mesafe_%02dcm.csv', d)), 'w');
    fprintf(fid, 't_ms,adc\n');
    fprintf(fid, '%d,%d\n', [t, adc]');
    fclose(fid);
end

kal = kalibrasyon(klasor, false);
ok = abs(kal.K - K0) / K0 < 0.03 && abs(kal.C - C0) < 3 && abs(kal.D0 - D00) < 0.15 ...
     && max(abs(kal.hata_cm)) < 0.3;
if ok
    fprintf('\nGECTI: parametreler geri bulundu (K %.1f / %.1f, C %.2f / %.2f, D0 %.3f / %.3f)\n', ...
            kal.K, K0, kal.C, C0, kal.D0, D00);
else
    fprintf('\nKALDI: K %.1f / %.1f, C %.2f / %.2f, D0 %.3f / %.3f, en buyuk hata %.2f cm\n', ...
            kal.K, K0, kal.C, C0, kal.D0, D00, max(abs(kal.hata_cm)));
end
end
