function ok = filtre_c_karsilastir(c_dosya)
%FILTRE_C_KARSILASTIR  Arduino/C filtresinin ciktisini MATLAB modeliyle karsilastirir.
%
%   ok = filtre_c_karsilastir('c_cikis.txt')
%
%   c_cikis.txt, ir_filtre_test.c programinin ciktisidir (deger * 256).
%   MATLAB modeli gurultu_filtresi.m icindeki onerilen filtredir.

if nargin < 1, c_dosya = 'c_cikis.txt'; end
s = gurultu_filtresi();
c = load(c_dosya);
m = s.filtreli * 256;

if numel(c) ~= numel(m)
    fprintf('KALDI: ornek sayisi farkli (C %d, MATLAB %d)\n', numel(c), numel(m));
    ok = false;
    return;
end
fark = abs(c(:) - m(:));
if all(fark == 0)
    fprintf('GECTI: C filtresi %d orneğin hepsinde MATLAB modeliyle bit bit ayni.\n', numel(c));
    ok = true;
    % ir_filtre_matlab.m (kalibrasyonda kullanilan) da ayni sonucu vermeli
    [~, q8] = ir_filtre_matlab(s.ham, 2);
    if isequal(q8(:), c(:))
        fprintf('GECTI: ir_filtre_matlab.m de C filtresiyle bit bit ayni.\n');
    else
        fprintf('KALDI: ir_filtre_matlab.m C filtresinden farkli.\n');
        ok = false;
    end
else
    i = find(fark > 0, 1);
    fprintf('KALDI: %d ornekte fark var, ilki %d. ornek (C %d, MATLAB %g)\n', nnz(fark), i, c(i), m(i));
    ok = false;
end
end
