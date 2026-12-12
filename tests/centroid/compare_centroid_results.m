function ok = compare_centroid_results(out_dir)
%COMPARE_CENTROID_RESULTS  RTL simulasyon sonuclarini referans modelle karsilastirir.
%
%   ok = compare_centroid_results('out')
%
%   <out_dir>/expected.txt ile <out_dir>/rtl_results.txt satir satir,
%   bit-esdeger olarak karsilastirilir. Hepsi ayniysa ok = true.

if nargin < 1
    out_dir = 'out';
end

exp_res = load(fullfile(out_dir, 'expected.txt'));
rtl_res = load(fullfile(out_dir, 'rtl_results.txt'));

if size(exp_res, 1) ~= size(rtl_res, 1)
    fprintf('HATA: kare sayisi farkli (beklenen %d, RTL %d)\n', size(exp_res, 1), size(rtl_res, 1));
    ok = false;
    return;
end

diff_rows = find(any(exp_res ~= rtl_res, 2));
if isempty(diff_rows)
    fprintf('GECTI: %d karenin hepsi referans modelle bire bir ayni.\n', size(exp_res, 1));
    ok = true;
else
    fprintf('KALDI: %d karede fark var.\n', numel(diff_rows));
    for k = diff_rows(:)'
        fprintf('  kare %d: beklenen [%d %d %d %d], RTL [%d %d %d %d]\n', k, exp_res(k, :), rtl_res(k, :));
    end
    ok = false;
end

% Ozet: bulunan hedeflerin piksel cinsinden konumu
found_rows = exp_res(:, 1) == 1;
fprintf('Hedef bulunan kare: %d / %d\n', nnz(found_rows), size(exp_res, 1));
end
