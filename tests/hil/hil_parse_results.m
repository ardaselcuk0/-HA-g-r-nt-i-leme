function [res, n_bad] = hil_parse_results(bytes)
%HIL_PARSE_RESULTS  FPGA'dan gelen bayt akisini sonuc paketlerine ayirir.
%
%   [res, n_bad] = hil_parse_results(bytes)
%
%   bytes : FPGA'dan alinan baytlar (vektor, 0-255)
%   res   : Kx4 matris, her satir [found cx cy count]
%           (cx, cy Q.4 sabit nokta: piksel = deger / 16)
%   n_bad : kontrol baytı tutmayan paket sayisi
%
%   Paket: 0x5A, bayraklar, cx_hi, cx_lo, cy_hi, cy_lo, n_2, n_1, n_0, kontrol
%   kontrol = bayt 2..9'un XOR'u (MATLAB indeksiyle)

b = double(bytes(:)).';
res = zeros(0, 4);
n_bad = 0;
k = 1;
while k + 9 <= numel(b)
    if b(k) ~= 90            % 90 = 0x5A
        k = k + 1;
        continue;
    end
    p = b(k:k + 9);
    chk = 0;
    for m = 2:9
        chk = bitxor(chk, p(m));
    end
    if chk ~= p(10)
        n_bad = n_bad + 1;
        k = k + 1;           % yanlis baslangic olabilir, bir bayt kaydir
        continue;
    end
    found = bitand(p(2), 1);
    cx = p(3) * 256 + p(4);
    cy = p(5) * 256 + p(6);
    cnt = p(7) * 65536 + p(8) * 256 + p(9);
    res(end + 1, :) = [found, cx, cy, cnt]; %#ok<AGROW>
    k = k + 10;
end
end
