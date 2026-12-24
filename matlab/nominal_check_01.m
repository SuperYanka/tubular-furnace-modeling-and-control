clear;
clc;
close all;

% Номинальные входы
Gpal = 0.9;
T1m  = 200;
Gm   = 2.5;

% Начальное приближение температур, K
x0 = [
    260 + 273.15;
    350 + 273.15;
    1000 + 273.15;
    666 + 273.15
];

options = optimoptions('fsolve', ...
    'Display','iter');

[x, fval, exitflag] = fsolve( ...
    @(x) furnace_static(x,Gpal,T1m,Gm), ...
    x0, ...
    options);

% Перевод в градусы Цельсия
T2m = x(1) - 273.15;
T3m = x(2) - 273.15;
T2g = x(3) - 273.15;
T3g = x(4) - 273.15;

fprintf('\nRESULTS\n');
fprintf('T2m = %.2f C\n', T2m);
fprintf('T3m = %.2f C\n', T3m);
fprintf('T2g = %.2f C\n', T2g);
fprintf('T3g = %.2f C\n', T3g);
fprintf('exitflag = %d\n', exitflag);

disp('Residuals:');
disp(fval);