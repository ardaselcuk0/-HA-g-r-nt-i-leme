function generate_hil_vectors(out_dir)
%GENERATE_HIL_VECTORS  tb_hil_top.v icin PC->FPGA bayt akisi ve beklenen sonuclari uretir.
%
%   generate_hil_vectors('out')
%
%   Senaryo:
%     1) Baslangicta cop baytlar (0xA5 icermez) -> FPGA yok saymali
%     2) Tam kareler (farkli esiklerle, ici 0xA5 degerli piksel de iceren)
%     3) Yarim kalan bir kare + uzun bekleme -> FPGA zaman asimiyla iptal etmeli
%     4) Ardindan yine tam kareler -> normal calismaya donmeli
%
%   Testbench kucuk boyutla calisir: W = 32, H = 24 (tb_hil_top.v ile ayni).

if nargin < 1, out_dir = 'out'; end
if ~exist(out_dir, 'dir'), mkdir(out_dir); end
addpath(fullfile('..', 'centroid'));          % centroid_golden.m

W = 32; H = 24; MIN_PIX = 8; FRAC = 4;
rand('seed', 11); %#ok<RAND>

stream = [];          % gonderilecek degerler (256 = bekleme isareti)
expected = zeros(0, 4);

% 1) Cop baytlar
stream = [stream, 1 2 3 255 0 90 17];

[XX, YY] = meshgrid(0:W-1, 0:H-1);
n_frames = 8;
for k = 1:n_frames
    img = uint8(floor(rand(H, W) * 60));
    r = 1 + floor(rand() * 5);
    disk = ((XX - rand() * (W - 1)).^2 + (YY - rand() * (H - 1)).^2) <= r^2;
    img(disk) = 200;
    img(3, 5) = 165;                                  % pikselin icinde 0xA5
    thr = 100 + floor(rand() * 60);
    if k == 3, img = uint8(zeros(H, W)); end          % bos kare
    if k == 4, thr = 165; end                         % 0xA5 = esik degeri
    stream = [stream, double(hil_build_frame_packet(img, thr))]; %#ok<AGROW>
    [f, cx, cy, n] = centroid_golden(img, thr, MIN_PIX, FRAC);
    expected(end + 1, :) = [f, cx, cy, n]; %#ok<AGROW>

    if k == 5
        % 3) Yarim kare: basligi ve 100 pikseli gonder, sonra bekle
        half = double(hil_build_frame_packet(uint8(zeros(H, W) + 250), 128));
        stream = [stream, half(1:102), 256]; %#ok<AGROW>
    end
end

fid = fopen(fullfile(out_dir, 'pc_to_fpga.hex'), 'w');
fprintf(fid, '%03x\n', stream);
fclose(fid);
fid = fopen(fullfile(out_dir, 'hil_expected.txt'), 'w');
fprintf(fid, '%d %d %d %d\n', expected.');
fclose(fid);
fprintf('%d tam kare + 1 yarim kare uretildi (%dx%d), %d bayt.\n', n_frames, W, H, nnz(stream < 256));
end
