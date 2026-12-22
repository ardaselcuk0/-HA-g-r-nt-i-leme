function dosya = ir_kayit_al(port, mesafe_cm, sure_s, klasor)
%IR_KAYIT_AL  sharp_ir_kayit.ino calisan Arduino'dan belirli surede kayit alip CSV'ye yazar.
%
%   ir_kayit_al('COM4', 10)                       % 10 cm, 5 s -> kalibrasyon_kayitlari/mesafe_10cm.csv
%   ir_kayit_al('COM4', 12.5, 8, 'kayitlar')      % 12.5 cm, 8 s, baska klasor
%   ir_kayit_al('COM4', [], 30)                   % mesafesiz serbest kayit -> kayit_YYYYMMDD_HHMMSS.csv
%
%   Kalibrasyon icin: hedefi bilinen mesafeye sabitleyin, komutu calistirin,
%   kayit bitene kadar hedefe dokunmayin. Sonra kalibrasyon('kalibrasyon_kayitlari').
%
%   Gereken: MATLAB R2019b veya ustu (serialport).

if nargin < 3 || isempty(sure_s), sure_s = 5; end
if nargin < 4 || isempty(klasor), klasor = 'kalibrasyon_kayitlari'; end
if ~exist(klasor, 'dir'), mkdir(klasor); end

if isempty(mesafe_cm)
    ad = sprintf('kayit_%s.csv', datestr(now, 'yyyymmdd_HHMMSS'));
elseif mesafe_cm == round(mesafe_cm)
    ad = sprintf('mesafe_%02dcm.csv', mesafe_cm);
else
    ad = sprintf('mesafe_%gcm.csv', mesafe_cm);
end
dosya = fullfile(klasor, ad);

s = serialport(port, 115200, 'Timeout', 2);
temizle = onCleanup(@() delete(s)); %#ok<NASGU>
configureTerminator(s, 'CR/LF');
pause(2);                 % port acilinca Arduino yeniden baslar; beklenir
flush(s);

fid = fopen(dosya, 'w');
fprintf(fid, 't_ms,adc,filtre_x256,mesafe_mm,durum\n');
n = 0;
tic;
fprintf('Kayit basladi: %s (%.0f s)...\n', dosya, sure_s);
while toc < sure_s
    satir = readline(s);
    if isempty(satir), continue; end
    satir = strtrim(char(satir));
    % Yalnizca 5 sayisal alanli satirlar alinir (baslik ve yarim satirlar atlanir)
    v = sscanf(satir, '%f,%f,%f,%f,%f');
    if numel(v) == 5
        fprintf(fid, '%s\n', satir);
        n = n + 1;
    end
end
fclose(fid);
fprintf('Bitti: %d satir yazildi (%.0f Hz).\n', n, n / sure_s);
if n < 0.8 * sure_s * 100
    fprintf('UYARI: beklenenden az satir geldi. Port ve baud hizini kontrol edin.\n');
end
end
