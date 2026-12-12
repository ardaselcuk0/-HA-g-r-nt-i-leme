function sonuc = hil_centroid_demo(port, n_frames, thresh)
%HIL_CENTROID_DEMO  Tang Nano 9K uzerindeki hil_top tasarimini MATLAB'dan test eder.
%
%   sonuc = hil_centroid_demo('COM5')            % Windows
%   sonuc = hil_centroid_demo('/dev/ttyUSB1')    % Linux
%   sonuc = hil_centroid_demo('COM5', 20, 128)   % 20 kare, esik 128
%
%   Her karede ekranda hareket eden parlak bir daire olan 160x120 goruntu
%   uretilir, UART ile FPGA'ya gonderilir ve FPGA'nin buldugu merkez,
%   MATLAB referans modelinin (centroid_golden) sonucuyla karsilastirilir.
%
%   Gereken: MATLAB R2019b veya ustu (serialport fonksiyonu).
%   Hangi port oldugunu bilmiyorsaniz: serialportlist("available")
%   Tang Nano 9K bilgisayarda iki port olarak gorunebilir (JTAG + seri);
%   biri calismazsa digerini deneyin.
%
%   sonuc: n_frames x 8 matris
%          [FPGA_found FPGA_cx FPGA_cy FPGA_n  MATLAB_found MATLAB_cx MATLAB_cy MATLAB_n]

if nargin < 2, n_frames = 10; end
if nargin < 3, thresh = 128; end

W = 160; H = 120;           % hil_top.v parametreleriyle ayni olmali
BAUD = 115200;              % hil_top.v BAUD parametresiyle ayni olmali
MIN_PIX = 8; FRAC = 4;
addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'centroid'));

s = serialport(port, BAUD, 'Timeout', 5);
cleanup = onCleanup(@() delete(s)); %#ok<NASGU>  fonksiyon bitince portu kapat
flush(s);

[XX, YY] = meshgrid(0:W-1, 0:H-1);
sonuc = zeros(n_frames, 8);
fig = figure('Name', 'FPGA HIL - agirlik merkezi');

for k = 1:n_frames
    % Hareket eden hedef
    t  = (k - 1) / max(n_frames - 1, 1);
    x0 = 20 + t * (W - 40);
    y0 = H / 2 + 30 * sin(2 * pi * t);
    img = uint8(30 + floor(rand(H, W) * 30));
    img(((XX - x0).^2 + (YY - y0).^2) <= 8^2) = 220;

    pkt = hil_build_frame_packet(img, thresh);
    tic;
    write(s, pkt, 'uint8');
    resp = read(s, 10, 'uint8');
    sure = toc;

    if numel(resp) < 10
        error('FPGA''dan yanit gelmedi (kare %d). Port, baud ve karta yukleme kontrol edilmeli.', k);
    end
    [r, n_bad] = hil_parse_results(resp);
    if n_bad > 0 || isempty(r)
        error('Bozuk paket geldi (kare %d): %s', k, mat2str(double(resp)));
    end
    [gf, gcx, gcy, gn] = centroid_golden(img, thresh, MIN_PIX, FRAC);
    sonuc(k, :) = [r(1, :), gf, gcx, gcy, gn];

    ayni = isequal(r(1, :), [gf, gcx, gcy, gn]);
    fprintf('Kare %2d: FPGA (%.2f, %.2f)  MATLAB (%.2f, %.2f)  %s  [%.2f s]\n', k, ...
            r(1, 2) / 16, r(1, 3) / 16, gcx / 16, gcy / 16, durum_yazisi(ayni), sure);

    figure(fig); clf;
    imshow(img); hold on;
    plot(gcx / 16 + 1, gcy / 16 + 1, 'go', 'MarkerSize', 14, 'LineWidth', 2);
    plot(r(1, 2) / 16 + 1, r(1, 3) / 16 + 1, 'r+', 'MarkerSize', 14, 'LineWidth', 2);
    title(sprintf('Kare %d   yesil: MATLAB   kirmizi: FPGA', k));
    drawnow;
end

n_ayni = nnz(all(sonuc(:, 1:4) == sonuc(:, 5:8), 2));
fprintf('\n%d / %d karede FPGA ve MATLAB bire bir ayni.\n', n_ayni, n_frames);
end

function y = durum_yazisi(ayni)
if ayni
    y = 'AYNI';
else
    y = 'FARKLI';
end
end
