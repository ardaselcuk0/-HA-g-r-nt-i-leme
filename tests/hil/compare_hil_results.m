function ok = compare_hil_results(out_dir)
%COMPARE_HIL_RESULTS  FPGA'dan gelen paketleri beklenen sonuclarla karsilastirir.
%
%   ok = compare_hil_results('out')

if nargin < 1, out_dir = 'out'; end

expected = load(fullfile(out_dir, 'hil_expected.txt'));
fid = fopen(fullfile(out_dir, 'fpga_to_pc.hex'), 'r');
bytes = fscanf(fid, '%x');
fclose(fid);

[res, n_bad] = hil_parse_results(bytes);
ok = true;
if n_bad > 0
    fprintf('HATA: %d pakette kontrol bayti tutmadi.\n', n_bad);
    ok = false;
end
if size(res, 1) ~= size(expected, 1)
    fprintf('HATA: %d sonuc bekleniyordu, %d geldi.\n', size(expected, 1), size(res, 1));
    ok = false;
    return;
end
bad = find(any(res ~= expected, 2));
if isempty(bad) && ok
    fprintf('GECTI: %d paketin hepsi dogru (kontrol bayti + icerik).\n', size(res, 1));
else
    for k = bad(:)'
        fprintf('  kare %d: beklenen [%d %d %d %d], gelen [%d %d %d %d]\n', k, expected(k, :), res(k, :));
    end
    ok = false;
end
end
