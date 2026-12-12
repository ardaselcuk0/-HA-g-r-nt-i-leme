function [found, cx, cy, n] = centroid_golden(img, thresh, min_pix, frac)
%CENTROID_GOLDEN  fpga/rtl/centroid.v modulunun bit-esdeger referans modeli.
%
%   [found, cx, cy, n] = centroid_golden(img, thresh, min_pix, frac)
%
%   img     : HxW uint8 gri seviye goruntu
%   thresh  : esik (piksel >= thresh ise hedef pikseli)
%   min_pix : hedef sayilmak icin gereken en az piksel sayisi
%   frac    : cikistaki kesir bit sayisi (Verilog'daki FRAC)
%
%   cx, cy  : sabit nokta koordinatlar, piksel = cx / 2^frac
%             (koordinat sistemi: sol ust kose (0,0), x saga, y asagi)
%   n       : hedef piksel sayisi
%
%   Bolme Verilog'daki gibi asagi yuvarlanir (floor). Toplamlar 2^53'ten
%   kucuk oldugu icin double ile hesap tam (kayipsiz) yapilir.

mask = img >= thresh;
[r, c] = find(mask);
n = numel(r);

if n < min_pix || n == 0
    found = 0;
    cx = 0;
    cy = 0;
    return;
end

sx = sum(c - 1);   % MATLAB indeksleri 1'den baslar, donanim 0'dan
sy = sum(r - 1);
scale = 2^frac;

found = 1;
cx = floor(sx * scale / n);
cy = floor(sy * scale / n);
end
