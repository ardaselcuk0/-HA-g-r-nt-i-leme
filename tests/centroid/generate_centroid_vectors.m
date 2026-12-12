function generate_centroid_vectors(out_dir)
%GENERATE_CENTROID_VECTORS  centroid.v testi icin uyaran ve beklenen sonuclari uretir.
%
%   generate_centroid_vectors('out')
%
%   Uretilen dosyalar:
%     <out_dir>/stimulus.hex  : testbench'in okudugu piksel akisi
%     <out_dir>/expected.txt  : referans modelin sonuclari (found cx cy count)
%
%   Test senaryolari (her biri ayri bir kare):
%     - Bos kare (hedef yok)
%     - Esigin hemen altinda/ustunde pikseller (esik siniri)
%     - MIN_PIX'ten kucuk leke (bulunmamali) ve tam MIN_PIX boyutunda leke
%     - Dort kosede ve kenarlarda hedef
%     - Tek piksel genisliginde dikey/yatay cizgi
%     - Tum kare parlak (en buyuk toplamlar)
%     - Gurultulu arka plan + rastgele konumlu daireler (rastgele testler)

if nargin < 1
    out_dir = 'out';
end
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end

W = 160;          % testte kullanilan cozunurluk (donanim 640x480'e kadar destekler)
H = 120;
THRESH = 128;     % testbench'e de ayni deger verilir
MIN_PIX = 8;
FRAC = 4;
N_RANDOM = 40;

rand('seed', 7);  %#ok<RAND>  MATLAB ve Octave'da ayni sekilde calisir
frames = {};

% 1) Bos kare
frames{end+1} = uint8(zeros(H, W) + 20);

% 2) Esik siniri: 127 sayilmamali, 128 sayilmali
img = uint8(zeros(H, W) + 127);
img(50:59, 70:79) = 128;
frames{end+1} = img;

% 3) MIN_PIX - 1 piksel (bulunmamali)
img = uint8(zeros(H, W));
img(10, 10:10 + MIN_PIX - 2) = 255;
frames{end+1} = img;

% 4) Tam MIN_PIX piksel (bulunmali)
img = uint8(zeros(H, W));
img(10, 10:10 + MIN_PIX - 1) = 255;
frames{end+1} = img;

% 5) Kose ve kenarlar
img = uint8(zeros(H, W)); img(1:4, 1:4) = 255;           frames{end+1} = img;
img = uint8(zeros(H, W)); img(1:4, W-3:W) = 255;         frames{end+1} = img;
img = uint8(zeros(H, W)); img(H-3:H, 1:4) = 255;         frames{end+1} = img;
img = uint8(zeros(H, W)); img(H-3:H, W-3:W) = 255;       frames{end+1} = img;

% 6) Ince cizgiler
img = uint8(zeros(H, W)); img(:, 37) = 200;              frames{end+1} = img;
img = uint8(zeros(H, W)); img(91, :) = 200;              frames{end+1} = img;

% 7) Tum kare parlak
frames{end+1} = uint8(zeros(H, W) + 255);

% 8) Rastgele daireler + gurultu
[XX, YY] = meshgrid(0:W-1, 0:H-1);
for k = 1:N_RANDOM
    r  = 2 + floor(rand() * 15);
    x0 = rand() * (W - 1);
    y0 = rand() * (H - 1);
    bg = floor(rand() * 100);
    img = uint8(bg + floor(rand(H, W) * 20));                % karanlik, gurultulu arka plan
    disk = ((XX - x0).^2 + (YY - y0).^2) <= r^2;
    img(disk) = uint8(180 + floor(rand(nnz(disk), 1) * 75)); % parlak hedef
    salt = rand(H, W) < 0.001;                                % seyrek parlak gurultu
    img(salt) = 255;
    frames{end+1} = img; %#ok<AGROW>
end

% Dosyalari yaz
fid_s = fopen(fullfile(out_dir, 'stimulus.hex'), 'w');
fid_e = fopen(fullfile(out_dir, 'expected.txt'), 'w');
if fid_s < 0 || fid_e < 0
    error('Cikis dosyalari acilamadi: %s', out_dir);
end

% Bayrak bitleri (tum kareler icin ayni): satir satir tarama sirasi
flags = zeros(H, W);
flags(:, W) = flags(:, W) + 512;     % eol
flags(1, 1) = flags(1, 1) + 1024;    % sof
flags(H, W) = flags(H, W) + 256;     % eof

for f = 1:numel(frames)
    img = frames{f};
    words = flags + double(img);
    % Kamera satir satir gonderir: once 1. satirin tum pikselleri, sonra 2. satir...
    % MATLAB sutun oncelikli oldugu icin devrik alip tek seferde yaziyoruz.
    words_t = words.';
    fprintf(fid_s, '%03x\n', words_t(:));
    [found, cx, cy, n] = centroid_golden(img, THRESH, MIN_PIX, FRAC);
    fprintf(fid_e, '%d %d %d %d\n', found, cx, cy, n);
end

fclose(fid_s);
fclose(fid_e);
fprintf('%d kare uretildi (%dx%d), dosyalar: %s\n', numel(frames), W, H, out_dir);
end
