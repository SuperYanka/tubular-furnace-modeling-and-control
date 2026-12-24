% Code-only preview extracted from section3_Gm_saturation.mlx
% Original Live Script is authoritative. This preview has not been executed.

clear;
clc;
close all;

%% =========================================================
%  1. МОДЕЛЬ ТРУБЧАСТОЇ ПЕЧІ
%  =========================================================

% Канал керування Gпал -> T3м
num_u = [10115 7590 42];
den   = [198062 159339 31709 344 0.96];

Wu = tf(num_u, den);


%% =========================================================
%  2. КЕРОВАНА КАНОНІЧНА ФОРМА
%  =========================================================

% Нормування коефіцієнтів
a = den / den(1);
b = num_u / den(1);

A = [0     1     0     0;
     0     0     1     0;
     0     0     0     1;
    -a(5) -a(4) -a(3) -a(2)];

B = [0;
     0;
     0;
     1];

C = [b(3) b(2) b(1) 0];

D = 0;

n = size(A,1);


%% =========================================================
%  3. ДИНАМІЧНИЙ КАНАЛ ЗБУРЕННЯ Gm -> T3м
%  =========================================================
%
% Динамічну форму каналу приймаємо аналогічною
% скоригованому каналу T1м -> T3м.
%
% Статичний коефіцієнт визначений шляхом
% локальної лінеаризації нелінійної моделі:
%
% dT3м/dGm = -58.868943 °C/(кг/с)

% Скоригований канал T1м -> T3м
num_T1 = [1000 798.63636 155.13636 0.8];

Wd_T1 = tf(num_T1, den);

% Локальна статична чутливість за Gm
K_Gm = -58.868943;

% Статичний коефіцієнт каналу T1м
K_T1 = dcgain(Wd_T1);

% Масштабування динамічної форми
scale_Gm = K_Gm / K_T1;

Wd_Gm = scale_Gm * Wd_T1;

disp('Передатна функція Gm -> T3м:');
Wd_Gm

fprintf('Статичний коефіцієнт Gm -> T3м = %.6f\n', ...
    dcgain(Wd_Gm));


%% =========================================================
%  4. ОТРИМАННЯ МАТРИЦІ ВПЛИВУ ЗБУРЕННЯ Bd
%  =========================================================

% Формуємо спільну двовхідну модель:
%
% Gпал --->|
%          |---> T3м
% Gm ----->|

sys_mimo = minreal(ss([Wu Wd_Gm]));

Am = sys_mimo.A;
Bm = sys_mimo.B;
Cm = sys_mimo.C;

% Перехід від внутрішньої реалізації MATLAB
% до нашої керованої канонічної форми

Co_m   = ctrb(Am, Bm(:,1));
Co_can = ctrb(A, B);

T = Co_m / Co_can;

% Матриця впливу Gm у канонічних координатах
Bd = T \ Bm(:,2);

fprintf('\nМатриця впливу збурення Gm, Bd:\n');
disp(Bd);

fprintf('Перевірка перетворення:\n');
fprintf('||Am*T - T*A|| = %.3e\n', norm(Am*T - T*A));
fprintf('||Bm1 - T*B||  = %.3e\n', norm(Bm(:,1) - T*B));
fprintf('||Cm*T - C||   = %.3e\n', norm(Cm*T - C));


%% =========================================================
%  5. PI-РЕГУЛЯТОР
%  =========================================================

Kp = 0.04003921;
Ki = 0.00038494;


%% =========================================================
%  6. LQI-РЕГУЛЯТОР
%  =========================================================

Aa = [A zeros(n,1);
     -C 0];

Ba = [B;
      0];

qy = 10;
qi = 1;
R  = 1e6;

Qx = qy * (C' * C) + 1e-8 * eye(n);

Qa = blkdiag(Qx, qi);

Ka = lqr(Aa, Ba, Qa, R);

Kx = Ka(1:n);
KI = Ka(end);

fprintf('\nLQI:\n');

fprintf('Kx = ');
fprintf('%.8g  ', Kx);

fprintf('\nKI = %.8g\n', KI);


%% =========================================================
%  7. ПАРАМЕТРИ ЕКСПЕРИМЕНТУ
%  =========================================================

% Задана температура
Tzad = 350;

% Номінальна витрата мазуту
Gm0 = 2.5;

% Витрата після збурення
Gm1 = 2.6;

% Ступінчаста зміна
dGm = Gm1 - Gm0;

% Момент виникнення збурення
td = 300;

% Тривалість моделювання
Tend = 2200;

% Крок виведення
dt = 0.1;

t = (0:dt:Tend)';


%% =========================================================
%  8. ОБМЕЖЕННЯ ВИТРАТИ ПАЛИВНОГО ГАЗУ
%  =========================================================

Gpal0 = 0.9;

Gpal_min = 0.7;
Gpal_max = 1.1;

% Межі у відхиленнях від номінального режиму
du_min = Gpal_min - Gpal0;   % -0.2
du_max = Gpal_max - Gpal0;   % +0.2


%% =========================================================
%  9. PI-СИСТЕМА З НАСИЧЕННЯМ ТА ANTI-WINDUP
%  =========================================================
%
% Розширений стан:
%
% zPI = [x1 x2 x3 x4 integral_error]

zPI0 = zeros(n+1,1);

[tPI, zPI] = ode45( ...
    @(tt,z) ode_PI_Gm( ...
        tt,z,A,B,Bd,C,Kp,Ki, ...
        td,dGm,du_min,du_max), ...
    t,zPI0);

xPI = zPI(:,1:n);

xiPI = zPI(:,end);

% Відхилення температури
yPI_delta = (C*xPI')';

% Абсолютна температура
T_PI = Tzad + yPI_delta;


%% Керувальна дія PI

uPI = zeros(size(tPI));

for k = 1:length(tPI)

    e = -yPI_delta(k);

    u_unsat = Kp*e + Ki*xiPI(k);

    uPI(k) = max(min(u_unsat,du_max),du_min);
end

Gpal_PI = Gpal0 + uPI;


%% =========================================================
%  10. LQI-СИСТЕМА З НАСИЧЕННЯМ ТА ANTI-WINDUP
%  =========================================================

zLQI0 = zeros(n+1,1);

[tLQI, zLQI] = ode45( ...
    @(tt,z) ode_LQI_Gm( ...
        tt,z,A,B,Bd,C,Ka, ...
        td,dGm,du_min,du_max), ...
    t,zLQI0);

xLQI = zLQI(:,1:n);

yLQI_delta = (C*xLQI')';

T_LQI = Tzad + yLQI_delta;


%% Керувальна дія LQI

uLQI = zeros(size(tLQI));

for k = 1:length(tLQI)

    u_unsat = -Ka*zLQI(k,:)';

    uLQI(k) = max(min(u_unsat,du_max),du_min);
end

Gpal_LQI = Gpal0 + uLQI;


%% =========================================================
%  11. СПІЛЬНИЙ ГРАФІК ТЕМПЕРАТУРИ
%  =========================================================

figure;

plot(tPI,T_PI,'LineWidth',1.5);
hold on;

plot(tLQI,T_LQI,'LineWidth',1.5);

yline(Tzad,'--','T_{зад} = 350 °C');

xline(td,':','Збурення');

grid on;

xlabel('Час, с');
ylabel('T_{3м}, °C');

title(['Реакція систем керування на збільшення ' ...
       'витрати мазуту']);

legend( ...
    'PI', ...
    'LQI', ...
    'T_{зад}', ...
    'G_m: 2.5 → 2.6 кг/с', ...
    'Location','best');


%% =========================================================
%  12. ГРАФІК КЕРУВАЛЬНИХ ДІЙ
%  =========================================================

figure;

plot(tPI,Gpal_PI,'LineWidth',1.5);
hold on;

plot(tLQI,Gpal_LQI,'LineWidth',1.5);

yline(Gpal_max,'--','Верхня межа');
yline(Gpal_min,'--','Нижня межа');
yline(Gpal0,':','Номінальне значення');

xline(td,':','Збурення');

grid on;

xlabel('Час, с');
ylabel('G_{пал}, кг/с');

title(['Керувальні дії PI та LQI ' ...
       'за зміни витрати мазуту']);

legend( ...
    'PI', ...
    'LQI', ...
    'G_{пал,max}', ...
    'G_{пал,min}', ...
    'G_{пал0}', ...
    'Location','best');


%% =========================================================
%  13. ПОКАЗНИКИ ЯКОСТІ
%  =========================================================

% Частина сигналу після появи збурення

idxPI = tPI >= td;
idxLQI = tLQI >= td;

tPI_after = tPI(idxPI);
tLQI_after = tLQI(idxLQI);

ePI = Tzad - T_PI(idxPI);
eLQI = Tzad - T_LQI(idxLQI);


%% Максимальне відхилення температури

DeltaTmax_PI = max(abs(ePI));

DeltaTmax_LQI = max(abs(eLQI));


%% Інтегральна абсолютна похибка

IAE_PI = trapz(tPI_after,abs(ePI));

IAE_LQI = trapz(tLQI_after,abs(eLQI));


%% Час відновлення
%
% Використовуємо ту саму область ±0.1 °C

tol = 0.1;

trec_PI = recoveryTime(tPI_after,ePI,tol) - td;

trec_LQI = recoveryTime(tLQI_after,eLQI,tol) - td;


%% =========================================================
%  14. ВИВЕДЕННЯ РЕЗУЛЬТАТІВ
%  =========================================================

fprintf('\n');
fprintf('=====================================================\n');
fprintf(' ЗБУРЕННЯ Gm: %.1f -> %.1f кг/с\n',Gm0,Gm1);
fprintf('=====================================================\n');

fprintf('\nPI:\n');

fprintf('DeltaTmax = %.4f °C\n', ...
    DeltaTmax_PI);

fprintf('Час відновлення = %.2f с\n', ...
    trec_PI);

fprintf('IAE = %.4f °C*с\n', ...
    IAE_PI);

fprintf('Gпал min = %.4f кг/с\n', ...
    min(Gpal_PI));

fprintf('Gпал max = %.4f кг/с\n', ...
    max(Gpal_PI));


fprintf('\nLQI:\n');

fprintf('DeltaTmax = %.4f °C\n', ...
    DeltaTmax_LQI);

fprintf('Час відновлення = %.2f с\n', ...
    trec_LQI);

fprintf('IAE = %.4f °C*с\n', ...
    IAE_LQI);

fprintf('Gпал min = %.4f кг/с\n', ...
    min(Gpal_LQI));

fprintf('Gпал max = %.4f кг/с\n', ...
    max(Gpal_LQI));


%% =========================================================
%  15. ДОДАТКОВЕ ПОРІВНЯННЯ ЕФЕКТИВНОСТІ
%  =========================================================

improvement_DeltaT = ...
    (DeltaTmax_PI - DeltaTmax_LQI) / ...
    DeltaTmax_PI * 100;

improvement_time = ...
    (trec_PI - trec_LQI) / ...
    trec_PI * 100;

improvement_IAE = ...
    (IAE_PI - IAE_LQI) / ...
    IAE_PI * 100;

fprintf('\nПокращення LQI відносно PI:\n');

fprintf('DeltaTmax: %.2f %%\n', ...
    improvement_DeltaT);

fprintf('Час відновлення: %.2f %%\n', ...
    improvement_time);

fprintf('IAE: %.2f %%\n', ...
    improvement_IAE);


%% =========================================================
%  ЛОКАЛЬНІ ФУНКЦІЇ
%  =========================================================

function dz = ode_PI_Gm( ...
    t,z,A,B,Bd,C,Kp,Ki, ...
    td,dGm,du_min,du_max)

    n = size(A,1);

    x = z(1:n);
    xi = z(end);

    % Вихід
    y = C*x;

    % Завдання незмінне:
    % r = 0 у координатах відхилень
    e = -y;

    % Необмежена керувальна дія
    u_unsat = Kp*e + Ki*xi;

    % Насичення
    u = max(min(u_unsat,du_max),du_min);

    % Збурення
    if t >= td
        d = dGm;
    else
        d = 0;
    end

    % Динаміка об'єкта
    xdot = A*x + B*u + Bd*d;


    %% Anti-windup
    %
    % Інтегратор зупиняється, якщо керування
    % перебуває у насиченні та похибка намагається
    % збільшити насичення.

    if (u_unsat >= du_max && e > 0) || ...
       (u_unsat <= du_min && e < 0)

        xidot = 0;

    else

        xidot = e;
    end

    dz = [xdot; xidot];
end


function dz = ode_LQI_Gm( ...
    t,z,A,B,Bd,C,Ka, ...
    td,dGm,du_min,du_max)

    n = size(A,1);

    x = z(1:n);

    % Вихід
    y = C*x;

    % Похибка
    e = -y;

    % Необмежена керувальна дія
    u_unsat = -Ka*z;

    % Насичення
    u = max(min(u_unsat,du_max),du_min);

    % Збурення
    if t >= td
        d = dGm;
    else
        d = 0;
    end

    % Динаміка об'єкта
    xdot = A*x + B*u + Bd*d;


    %% Anti-windup

    if (u_unsat >= du_max && e > 0) || ...
       (u_unsat <= du_min && e < 0)

        xidot = 0;

    else

        xidot = e;
    end

    dz = [xdot; xidot];
end


function tr = recoveryTime(t,e,tol)

    outside = find(abs(e) > tol);

    if isempty(outside)

        tr = t(1);
        return;
    end

    k = outside(end);

    if k >= length(t)

        tr = NaN;

    else

        tr = t(k+1);
    end
end
