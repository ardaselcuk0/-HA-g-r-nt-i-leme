function drone_duello(wc, kaydet)
%DRONE_DUELLO  Ayni kontrolcu, farkli filtreler: uc drone yan yana animasyon.
%
%   drone_duello              % agresif kontrolcu (wc = 14 rad/s), sadece izle
%   drone_duello(14, true)    % ayrica drone_duello.mp4 olarak kaydet (MATLAB)
%   drone_duello(4.4)         % yavas kontrolcu: ucu de kararli, farki motorlarda gor
%
%   Uc drone da 10 cm'de asili; 0,5 s'de hepsine "20 cm'ye cik" komutu verilir.
%   Kontrolcu ayni, tek fark sensor filtresi:
%     1) Filtre yok          : hizli ama sensor gurultusu motorlara titresim olarak gider
%     2) Medyan(3)           : siçramalari siler, az gecikme ekler
%     3) Medyan(5)+EMA(1/8)  : cok puruzsuz ama cok gecikmeli
%   Pervanelerin titremesi, motor komutundaki ani degisimlerle orantilidir.
%   Veriler irtifa_simulasyonu.m'den gelir (parametreler: irtifa_parametreleri.m).

if nargin < 1 || isempty(wc), wc = 14; end
if nargin < 2, kaydet = false; end

p = irtifa_parametreleri();
fprintf('Benzetim hesaplaniyor (wc = %.1f rad/s)...\n', wc);
s = irtifa_simulasyonu(p, wc, 1, false);

secim = {'Filtre yok', 'Medyan(3)', 'Medyan(5)+EMA(1/8)'};
idx = zeros(1, 3);
for k = 1:3
    idx(k) = find(strcmp(s.filtreler, secim{k}));
end
fa = irtifa_frekans_analizi(p, false);
gecikme = fa.gecikme_ms(idx);

t = s.t; dt = t(2) - t(1);
fps = 30;
adim = round(1 / fps / dt);
kareler = 1:adim:numel(t);
Z = s.z(:, idx) * 100;     % cm
U = s.u(:, idx);
hedef = 20;

% Cakma anini bul: yere degdi (z <= 0) ya da kontrolden cikti (z > 45 cm)
cakma = inf(1, 3);
for k = 1:3
    i0 = find(Z(:, k) <= 0 | Z(:, k) > 45 | ~isfinite(Z(:, k)), 1);
    if ~isempty(i0), cakma(k) = t(i0); end
end

renk = [0.85 0.33 0.10; 0.00 0.45 0.74; 0.47 0.67 0.19];
fig = figure('Name', 'Drone duellosu', 'Color', 'w', 'Position', [80 80 1200 640]);
ax = zeros(1, 3); govde = zeros(1, 3); kol = zeros(1, 3);
pL = zeros(1, 3); pR = zeros(1, 3); yazi = zeros(1, 3);
for k = 1:3
    ax(k) = subplot(1, 3, k);
    set(ax(k), 'Position', [0.05 + 0.32 * (k - 1), 0.10, 0.27, 0.72]);
    hold on; axis([-12 12 -2 40]); set(gca, 'XTick', []);
    fill([-12 12 12 -12], [-2 -2 0 0], [0.55 0.45 0.35], 'EdgeColor', 'none');   % zemin
    plot([-12 12], [hedef hedef], 'k--');
    text(-11.5, hedef - 1.8, 'hedef 20 cm', 'FontSize', 9);    % pervanelerin altinda kalsin
    kol(k)  = plot([-7 7], [10 10], '-', 'Color', [0.2 0.2 0.2], 'LineWidth', 3);
    govde(k) = plot(0, 10, 's', 'MarkerSize', 16, 'MarkerFaceColor', renk(k, :), 'MarkerEdgeColor', 'k');
    pL(k) = plot([-9.5 -4.5], [11 11], '-', 'Color', renk(k, :), 'LineWidth', 4);
    pR(k) = plot([4.5 9.5], [11 11], '-', 'Color', renk(k, :), 'LineWidth', 4);
    yazi(k) = text(0, 36, '', 'HorizontalAlignment', 'center', 'FontSize', 16, 'FontWeight', 'bold');
    title({secim{k}, sprintf('sensor yolu gecikmesi %.0f ms', gecikme(k))}, 'FontSize', 12);
    if k == 1, ylabel('Irtifa (cm)'); end
end
zaman_yazi = annotation('textbox', [0.40 0.01 0.2 0.05], 'String', '', 'EdgeColor', 'none', ...
                        'HorizontalAlignment', 'center', 'FontSize', 12);
annotation('textbox', [0.05 0.93 0.9 0.06], 'String', ...
    sprintf('Ayni PD kontrolcu (w_c = %.1f rad/s), tek fark sensor filtresi', wc), ...
    'EdgeColor', 'none', 'HorizontalAlignment', 'center', 'FontSize', 13, 'FontWeight', 'bold');

if kaydet
    vw = VideoWriter(fullfile(fileparts(mfilename('fullpath')), 'drone_duello.mp4'), 'MPEG-4');
    vw.FrameRate = fps;
    open(vw);
end

for i = kareler
    for k = 1:3
        if t(i) >= cakma(k)
            z = 1.2;                                              % yerde, yan yatmis
            set(yazi(k), 'String', 'CAKILDI!', 'Color', [0.8 0 0]);
            titresim = 0;
        else
            z = Z(i, k);
            if t(i) > 0.5 && abs(z - hedef) < 1
                set(yazi(k), 'String', 'hedefte', 'Color', [0 0.5 0]);
            else
                set(yazi(k), 'String', '');
            end
            j = max(1, i - adim);
            titresim = min(2.5, 0.25 * abs(U(i, k) - U(j, k)));   % motor komutundaki ani degisim
        end
        egim = 0;
        if t(i) >= cakma(k), egim = 1.5; end                        % cakinca yan yatar
        jx = titresim * (2 * rand() - 1);
        jy = titresim * (2 * rand() - 1) * 0.4;
        set(govde(k), 'XData', jx, 'YData', z + 0.6);
        set(kol(k), 'XData', [-7 7] + jx, 'YData', z + 0.6 + [-egim egim] + jy);
        set(pL(k), 'XData', [-9.5 -4.5] + jx, 'YData', z + 1.6 - egim + jy * [1 -1]);
        set(pR(k), 'XData', [4.5 9.5] + jx, 'YData', z + 1.6 + egim - jy * [1 -1]);
    end
    set(zaman_yazi, 'String', sprintf('t = %.2f s', t(i)));
    drawnow;
    if kaydet
        writeVideo(vw, getframe(fig));
    else
        pause(1 / fps);
    end
end

if kaydet
    close(vw);
    fprintf('Video kaydedildi: drone_duello.mp4\n');
end
for k = 1:3
    if isfinite(cakma(k))
        fprintf('%-20s : %.2f s''de kontrolu kaybetti\n', secim{k}, cakma(k));
    else
        fprintf('%-20s : kararli, son irtifa %.1f cm\n', secim{k}, Z(end, k));
    end
end
end
