clear;

% Nel: número de elementos
% Nnel: número de nós por elemento
% Ndof: número de graus de liberdade por nó

nel_malha = 8;
nnel = 3;
ndof = 2;

% Parâmetros do problema
L = 6;
H = 3;
espessura = 1;
el = 200*10^6;
poisson = 0.3;
iopt = 1; % EPT

% Cargas
q = 2;
F = 2;

% x e y: Coordenadas dos nós
% nodes: Cada linha representa um elemento, com os índices dos nós que o formam
% nos_chave são os 5 nós da solução mínima
switch nel_malha
    case 3
        x = [0, 0, L/2, L, L];
        y = [0, H, H, 0, H];

        nodes = [1, 3, 2;
                 1, 4, 3;
                 4, 5, 3];

        nos_chave = [1, 2, 3, 4, 5];
        no_F = 3;
        arestas_q = [4, 5];

    case 4
        x = [0, 0, L/2, L/2, L, L];
        y = [0, H, 0, H, 0, H];

        nodes = [1, 3, 4;
                 1, 4, 2;
                 3, 5, 6;
                 3, 6, 4];

        nos_chave = [1, 2, 4, 5, 6];
        no_F = 4;
        arestas_q = [5, 6];

    case 8
        x = [0, 0, L/4, L/4, L/2, L/2, 3*L/4, 3*L/4, L, L];
        y = [0, H, 0, H, 0, H, 0, H, 0, H];

        nodes = [1, 3, 4;
                 1, 4, 2;
                 3, 5, 6;
                 3, 6, 4;
                 5, 7, 8;
                 5, 8, 6;
                 7, 9, 10;
                 7, 10, 8];

        nos_chave = [1, 2, 6, 9, 10];
        no_F = 6;
        arestas_q = [9, 10];

    otherwise
        error('nel_malha deve ser 3, 4 ou 8.');
end

% nel: Número de elementos
% nnode: Número de nós
% sdof: Número de graus de liberdade
nel = size(nodes, 1);
nnode = length(x);
sdof = nnode * ndof;

% Acha nós com corrdenadas zero, cria vetor de zeros para os GDLs
% bcdof = GDLs com condições de contorno
% bcval = valores das condições de contorno (0 para todos)
nos_engaste = find(abs(x) < 1e-12);
bcdof = zeros(1, 2 * length(nos_engaste));
bcval = zeros(1, 2 * length(nos_engaste));
for k = 1:length(nos_engaste)
    no = nos_engaste(k);
    bcdof(2*k - 1) = (no - 1) * ndof + 1; % GDL em x
    bcval(2*k - 1) = 0; % u = 0
    bcdof(2*k) = (no - 1) * ndof + 2; % GDL em y
    bcval(2*k) = 0; % v = 0
end

% Cria matrizes globais
ff = zeros(sdof, 1);
kk = zeros(sdof, sdof);
index = zeros(nnel*ndof, 1);

% Aplica força F no nó correspondente do GDL
ff((no_F - 1)*ndof + 2) = ff((no_F - 1)*ndof + 2) - F;

% Corre pela aresta em que se atua a carga distribuída (Não necessariamente tem só um par)
for r = 1:size(arestas_q, 1)
    na = arestas_q(r, 1);
    nb = arestas_q(r, 2);
    L_aresta = hypot(x(nb) - x(na), y(nb) - y(na));
    ff((na - 1)*ndof + 1) = ff((na - 1)*ndof + 1) + q * L_aresta / 2;
    ff((nb - 1)*ndof + 1) = ff((nb - 1)*ndof + 1) + q * L_aresta / 2;
end

% Pega matriz constitutiva
matmtrx = fematiso(iopt, el, poisson);
B_elem = cell(nel, 1);

% Para cada elemento, mescla matriz local à global
for iel = 1:nel

    nd = nodes(iel, :);

    x1 = x(nd(1)); y1 = y(nd(1));
    x2 = x(nd(2)); y2 = y(nd(2));
    x3 = x(nd(3)); y3 = y(nd(3));

    area = 0.5 * ((x2 - x1)*(y3 - y1) - (x3 - x1)*(y2 - y1));

    % Derivadas das funções de forma
    dhdx = [y2 - y3, y3 - y1, y1 - y2] / (2 * area);
    dhdy = [x3 - x2, x1 - x3, x2 - x1] / (2 * area);

    kinmtx2 = fekine2d(nnel, dhdx, dhdy); % Matriz cinemática B
    B_elem{iel} = kinmtx2;
    k = espessura * area * (kinmtx2' * matmtrx * kinmtx2); % Sanduíche
    index = feeldof(nd, nnel, ndof);
    kk = feasmbl1(kk, k, index);

end

[kk, ff] = feaplyc2(kk, ff, bcdof, bcval); % Aplica condições de contorno

fsol = kk \ ff;

% Salva tensões e deformações para plot
deformacoes = zeros(nel, 3);
tensoes = zeros(nel, 3);

for iel = 1:nel
    nd = nodes(iel, :);
    index = feeldof(nd, nnel, ndof);
    u_el = fsol(index);

    eps_el = B_elem{iel} * u_el;
    sig_el = matmtrx * eps_el;

    deformacoes(iel, :) = eps_el';
    tensoes(iel, :) = sig_el';
end

fprintf('\n=== DESLOCAMENTOS NODAIS (%d Elementos) ===\n', nel);
fprintf('%-4s  %-8s  %-8s  %-14s  %-14s\n', 'Nó', 'x (m)', 'y (m)', 'u (m)', 'v (m)');
fprintf('%s\n', repmat('-', 1, 56));
for i = 1:nnode
    gdl_u = (i - 1) * ndof + 1;
    gdl_v = (i - 1) * ndof + 2;
    fprintf(' %-3d  %8.2f  %8.2f  %14.4e  %14.4e\n', ...
            i, x(i), y(i), fsol(gdl_u), fsol(gdl_v));
end
fprintf('%s\n', repmat('-', 1, 56));

fprintf('\n=== TENSÕES POR ELEMENTO (%d Elementos) ===\n', nel);
fprintf('%-5s  %-13s  %-13s  %-13s\n', ...
        'Elem', 'sigma_x (kPa)', 'sigma_y (kPa)', 'tau_xy (kPa)');
fprintf('%s\n', repmat('-', 1, 48));
for iel = 1:nel
    fprintf(' %-4d  %13.4f  %13.4f  %13.4f\n', ...
            iel, tensoes(iel, 1), tensoes(iel, 2), tensoes(iel, 3));
end
fprintf('%s\n', repmat('-', 1, 48));
