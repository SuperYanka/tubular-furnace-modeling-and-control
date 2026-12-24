% Code-only preview extracted from section3_Gm_sensitivity.mlx
% Original Live Script is authoritative. This preview has not been executed.

clear;
clc;
close all;

%% Номінальна робоча точка

Gpal0 = 0.9;
T1m0  = 200;
Gm0   = 2.5;

% Початкове наближення для fsolve, K
x0 = [
    260 + 273.15;
    350 + 273.15;
    1000 + 273.15;
    666 + 273.15
];

opts = optimoptions('fsolve', ...
    'Display','none', ...
    'FunctionTolerance',1e-10, ...
    'StepTolerance',1e-10);


%% 1. Номінальна температура

[x_nom,~,exit_nom] = fsolve( ...
    @(x) furnace_static(x,Gpal0,T1m0,Gm0), ...
    x0,opts);

if exit_nom <= 0
    error('Не вдалося знайти номінальний режим.');
end

T3m_nom = x_nom(2) - 273.15;

fprintf('Номінальний режим:\n');
fprintf('Gm  = %.4f кг/с\n',Gm0);
fprintf('T3m = %.6f °C\n\n',T3m_nom);


%% 2. Чисельне визначення похідної dT3m/dGm
%
% Центральна різниця:
%
%        T3m(Gm0+h) - T3m(Gm0-h)
% K_Gm = -------------------------
%                   2h

h_values = [0.1 0.05 0.02 0.01 0.005];

fprintf('=====================================================\n');
fprintf(' ЧИСЕЛЬНА ОЦІНКА dT3m/dGm У НОМІНАЛЬНІЙ ТОЧЦІ\n');
fprintf('=====================================================\n');
fprintf(' h        T3m(-h), C    T3m(+h), C    K_Gm, C/(kg/s)\n');
fprintf('-----------------------------------------------------\n');

K_values = zeros(size(h_values));

for i = 1:length(h_values)

    h = h_values(i);

    % Gm0 - h
    [x_minus,~,exit_minus] = fsolve( ...
        @(x) furnace_static(x,Gpal0,T1m0,Gm0-h), ...
        x_nom,opts);

    % Gm0 + h
    [x_plus,~,exit_plus] = fsolve( ...
        @(x) furnace_static(x,Gpal0,T1m0,Gm0+h), ...
        x_nom,opts);

    if exit_minus <= 0 || exit_plus <= 0
        error('fsolve не зійшовся для h = %.5f',h);
    end

    T3m_minus = x_minus(2) - 273.15;
    T3m_plus  = x_plus(2)  - 273.15;

    K_values(i) = ...
        (T3m_plus - T3m_minus)/(2*h);

    fprintf('%-8.4f %-13.6f %-13.6f %-15.6f\n', ...
        h,T3m_minus,T3m_plus,K_values(i));
end


%% 3. Остаточна локальна чутливість

% Беремо результат для h = 0.01 кг/с
idx = find(abs(h_values-0.01) < 1e-12);

K_Gm = K_values(idx);

fprintf('\n====================================\n');
fprintf('ЛОКАЛЬНА ЧУТЛИВІСТЬ\n');
fprintf('====================================\n');

fprintf('K_Gm = dT3m/dGm = %.6f °C/(кг/с)\n',K_Gm);


%% 4. Перевірка для майбутнього збурення 2.5 -> 2.8 кг/с

DeltaGm = 2.8 - 2.5;

DeltaT_linear = K_Gm * DeltaGm;

fprintf('\nДля DeltaGm = %.2f кг/с:\n',DeltaGm);
fprintf('Лінійна оцінка DeltaT3m = %.4f °C\n', ...
    DeltaT_linear);


%% 5. Реальний статичний розрахунок при Gm = 2.8

[x_28,~,exit_28] = fsolve( ...
    @(x) furnace_static(x,Gpal0,T1m0,2.8), ...
    x_nom,opts);

if exit_28 > 0

    T3m_28 = x_28(2) - 273.15;

    fprintf('T3m при Gm = 2.8 кг/с = %.4f °C\n',T3m_28);

    fprintf('Фактична статична зміна = %.4f °C\n', ...
        T3m_28-T3m_nom);
end
