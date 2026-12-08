max_dim  = max([max(x) - min(x), max(y) - min(y)]);
max_disp = max(abs(fsol));
scale    = 0.15 * max_dim / max_disp;
fprintf('Fator de amplificação: x%.2e\n', scale);

x_def = zeros(1, nnode);
y_def = zeros(1, nnode);
for i = 1:nnode
    gdl_u = (i - 1) * ndof + 1;
    gdl_v = (i - 1) * ndof + 2;
    x_def(i) = x(i) + scale * fsol(gdl_u);
    y_def(i) = y(i) + scale * fsol(gdl_v);
end

figure('Name', 'Chapa 2D - Deformada', 'Color', 'white');
hold on;
grid on;
axis equal;
title(sprintf('Deformada da Chapa (%d Elementos)', nel), ...
      'FontSize', 13, 'FontWeight', 'bold');
xlabel('x (m)', 'FontSize', 11);
ylabel('y (m)', 'FontSize', 11);

h_orig = [];
for e = 1:nel
    nd = nodes(e, :);
    tri_idx = [nd, nd(1)];
    h = plot(x(tri_idx), y(tri_idx), 'b-', 'LineWidth', 2);
    if e == 1
        h_orig = h;
    end
    xc = mean(x(nd));
    yc = mean(y(nd));
    text(xc, yc, sprintf('E%d', e), 'Color', [0 0 0.75], ...
         'FontSize', 9, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
end

plot(x, y, 'bs', 'MarkerSize', 7, 'MarkerFaceColor', 'b');
for i = 1:nnode
    text(x(i) - 0.12, y(i) + 0.12, sprintf('N%d', i), ...
         'Color', [0 0 0.8], 'FontSize', 8, 'FontWeight', 'bold');
end

h_def = [];
for e = 1:nel
    nd = nodes(e, :);
    tri_idx = [nd, nd(1)];
    h = plot(x_def(tri_idx), y_def(tri_idx), 'r--', 'LineWidth', 1.8, ...
             'Color', [0.85 0.1 0.1]);
    if e == 1
        h_def = h;
    end
end

plot(x_def, y_def, 'ro', 'MarkerSize', 6, ...
     'MarkerFaceColor', [0.85 0.1 0.1], 'Color', [0.85 0.1 0.1]);
for k = 1:length(nos_chave)
    i = nos_chave(k);
    text(x_def(i) + 0.08, y_def(i) - 0.14, sprintf('N%d''', i), ...
         'Color', [0.7 0 0], 'FontSize', 8);
end

all_x = [x, x_def];
all_y = [y, y_def];
margem_x = 0.15 * (max(all_x) - min(all_x));
margem_y = 0.20 * (max(all_y) - min(all_y));

x_min_lim = floor((min(all_x) - margem_x) * 2) / 2;
x_max_lim = ceil((max(all_x) + margem_x) * 2) / 2;
y_min_lim = floor((min(all_y) - margem_y) * 2) / 2;
y_max_lim = ceil((max(all_y) + margem_y) * 2) / 2;

xlim([x_min_lim, x_max_lim]);
ylim([y_min_lim, y_max_lim]);

legend([h_orig, h_def], {'Original', 'Deformada'}, ...
       'Location', 'northeast', 'FontSize', 10);

hold off;

figure('Name', 'Chapa 2D - Tensões', 'Color', 'white');
titulos_tensoes = {'\sigma_x (kPa)', '\sigma_y (kPa)', '\tau_{xy} (kPa)'};

for comp = 1:3
    subplot(1, 3, comp);
    hold on;
    for iel = 1:nel
        nd = nodes(iel, :);
        val = tensoes(iel, comp);
        patch(x(nd), y(nd), val, 'EdgeColor', 'k', 'LineWidth', 1.2);
        text(mean(x(nd)), mean(y(nd)), sprintf('E%d\n%.2f', iel, val), ...
             'HorizontalAlignment', 'center', 'FontSize', 8, 'FontWeight', 'bold');
    end
    colorbar;
    axis equal;
    grid on;
    title(sprintf('%s - %d Elementos', titulos_tensoes{comp}, nel), ...
          'FontSize', 11, 'FontWeight', 'bold');
    xlabel('x (m)', 'FontSize', 10);
    ylabel('y (m)', 'FontSize', 10);
    hold off;
end
