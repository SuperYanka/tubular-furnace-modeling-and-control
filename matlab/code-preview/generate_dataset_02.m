% Code-only preview extracted from generate_dataset_02.mlx
% Original Live Script is authoritative. This preview has not been executed.

clear;
clc;
close all;

x0 = [
    260 + 273.15;
    350 + 273.15;
    1000 + 273.15;
    666 + 273.15
];

Gpal_values = linspace(0.7,1.1,11);
T1m_values  = linspace(180,220,11);
Gm_values   = linspace(2.0,3.0,11);

data = [];

Gpal_vec = linspace(0.7, 1.1, 30);

T3m_vec = zeros(size(Gpal_vec));

for i = 1:length(Gpal_vec)

    Gpal = Gpal_vec(i);

    [x,~,exitflag] = fsolve( ...
        @(x) furnace_static(x,Gpal,200,2.5), ...
        x0, ...
        optimoptions('fsolve','Display','none'));

    if exitflag > 0
        T3m_vec(i) = x(2) - 273.15;
    else
        T3m_vec(i) = NaN;
    end
end

figure;
plot(Gpal_vec,T3m_vec,'LineWidth',2);
grid on;

xlabel('G_{пал}, кг/с');
ylabel('T_{3м}, °C');
title('Статична характеристика трубчастої печі');



for i = 1:length(Gpal_values)
    for j = 1:length(T1m_values)
        for k = 1:length(Gm_values)

            Gpal = Gpal_values(i);
            T1m  = T1m_values(j);
            Gm   = Gm_values(k);

            [x,~,exitflag] = fsolve( ...
                @(x) furnace_static(x,Gpal,T1m,Gm), ...
                x0, ...
                optimoptions('fsolve','Display','none'));

            if exitflag > 0

                T2m = x(1)-273.15;
                T3m = x(2)-273.15;
                T2g = x(3)-273.15;
                T3g = x(4)-273.15;

                % Проверка физического смысла
                if T1m < T2m && T2m < T3m && ...
                   T2g < 1500 && T3g < T2g

                    data(end+1,:) = ...
                        [Gpal T1m Gm T3m];

                end
            end
        end
    end
end

dataset = array2table(data, ...
    'VariableNames', ...
    {'Gpal','T1m','Gm','T3m'});

save('dataset.mat','dataset');

writetable(dataset,'dataset.csv');

disp(dataset(1:10,:));
fprintf('Number of samples: %d\n',height(dataset));

fprintf('\nDATASET RANGES\n');

fprintf('Gpal: %.3f ... %.3f kg/s\n', ...
    min(dataset.Gpal), max(dataset.Gpal));

fprintf('T1m: %.2f ... %.2f C\n', ...
    min(dataset.T1m), max(dataset.T1m));

fprintf('Gm: %.3f ... %.3f kg/s\n', ...
    min(dataset.Gm), max(dataset.Gm));

fprintf('T3m: %.2f ... %.2f C\n', ...
    min(dataset.T3m), max(dataset.T3m));


figure;

Gpal_nom = 0.9;
T1m_nom  = 200;

tol = 1e-6;

idx = abs(dataset.Gpal-Gpal_nom) < tol & ...
      abs(dataset.T1m-T1m_nom) < tol;

data_Gm = dataset(idx,:);

plot(data_Gm.Gm, ...
     data_Gm.T3m, ...
     'o-', ...
     'LineWidth',2, ...
     'MarkerSize',6);

grid on;

xlabel('G_m, кг/с');
ylabel('T_{3м}, °C');

title('Вплив витрати мазуту на температуру після печі');

exportgraphics( ...
    gcf, ...
    'figures/T3m_vs_Gm.png', ...
    'Resolution',300);

figure;

T1m_nom = 200;
Gm_nom  = 2.5;

idx = abs(dataset.T1m-T1m_nom) < tol & ...
      abs(dataset.Gm-Gm_nom) < tol;

data_Gpal = dataset(idx,:);

plot(data_Gpal.Gpal, ...
     data_Gpal.T3m, ...
     's-', ...
     'LineWidth',2, ...
     'MarkerSize',6);

grid on;

xlabel('G_{пал}, кг/с');
ylabel('T_{3м}, °C');

title('Вплив витрати палива на температуру після печі');

exportgraphics( ...
    gcf, ...
    'figures/T3m_vs_Gpal.png', ...
    'Resolution',300);

idx = abs(dataset.Gm-Gm_nom) < tol;

surfData = dataset(idx,:);

Gpal_unique = unique(surfData.Gpal);
T1m_unique  = unique(surfData.T1m);

[Gpal_grid,T1m_grid] = meshgrid( ...
    Gpal_unique, ...
    T1m_unique);

T3m_grid = zeros(size(Gpal_grid));

for i = 1:length(T1m_unique)
    for j = 1:length(Gpal_unique)

        row = surfData( ...
            abs(surfData.Gpal-Gpal_unique(j)) < tol & ...
            abs(surfData.T1m-T1m_unique(i)) < tol, :);

        T3m_grid(i,j) = row.T3m;
    end
end

figure;

surf( ...
    Gpal_grid, ...
    T1m_grid, ...
    T3m_grid);

shading interp;
colorbar;
grid on;

xlabel('G_{пал}, кг/с');
ylabel('T_{1м}, °C');
zlabel('T_{3м}, °C');

title('Статична характеристика трубчастої печі');

exportgraphics( ...
    gcf, ...
    'figures/T3m_surface.png', ...
    'Resolution',300);

fprintf('\nNominal selections check:\n');

fprintf('Gpal = 0.9: %d rows\n', ...
    sum(abs(dataset.Gpal-0.9) < tol));

fprintf('T1m = 200: %d rows\n', ...
    sum(abs(dataset.T1m-200) < tol));

fprintf('Gm = 2.5: %d rows\n', ...
    sum(abs(dataset.Gm-2.5) < tol));
