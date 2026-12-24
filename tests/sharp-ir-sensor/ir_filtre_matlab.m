function [y, q8] = ir_filtre_matlab(adc, k)
%IR_FILTRE_MATLAB  Onerilen filtrenin (medyan(3) + EMA(1/2^k)) MATLAB gerceklemesi.
%
%   [y, q8] = ir_filtre_matlab(adc)      % k = 2 (alfa = 1/4)
%   [y, q8] = ir_filtre_matlab(adc, k)
%
%   adc : ham ADC ornekleri (vektor)
%   y   : filtreli deger (ADC birimi, kesirli)
%   q8  : ayni deger * 256 (tamsayi); arduino/sharp_ir_kayit/ir_filtre.h ile bit bit ayni
%
%   Nedenseldir: her cikis yalnizca o ana kadarki ornekleri kullanir.

if nargin < 2, k = 2; end
x = double(adc(:));
n = numel(x);
q8 = zeros(n, 1);
if n == 0
    y = q8;
    return;
end

xp = [x(1); x(1); x];              % pencere ilk ornekle doldurulur
acc = x(1) * 256;
for i = 1:n
    m = median(xp(i:i + 2));
    acc = acc + floor((m * 256 - acc) / 2^k);
    q8(i) = acc;
end
y = q8 / 256;
end
