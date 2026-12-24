% Code-only preview extracted from section3_setpoint_saturation.mlx
% Original Live Script is authoritative. This preview has not been executed.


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

n = size(A,1);

%% =========================================================
%  3. PI-РЕГУЛЯТОР
%  =========================================================

Kp = 0.04003921;
Ki = 0.00038494;

%% =========================================================
%  4. LQI-РЕГУЛЯТОР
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

fprintf('LQI:\n');
fprintf('Kx = ');
fprintf('%.8g  ', Kx);
fprintf('\nKI = %.8g\n\n', KI);

%% =========================================================
%  5. ПАРАМЕТРИ ЕКСПЕРИМЕНТУ
%  =========================================================

T0 = 350;           % початкова температура, °C
Tzad_new = 355;     % нове задане значення, °C
dTzad = Tzad_new - T0;

td = 100;           % момент зміни завдання, с
Tend = 1800;        % тривалість моделювання, с
dt = 0.1;

t = (0:dt:Tend)';

% Номінальна витрата палива
Gpal0 = 0.9;

% Обмеження
Gpal_min = 0.7;
Gpal_max = 1.1;

du_min = Gpal_min - Gpal0;   % -0.2
du_max = Gpal_max - Gpal0;   % +0.2

%% =========================================================
%  6. PI З НАСИЧЕННЯМ ТА ANTI-WINDUP
%  =========================================================

zPI0 = zeros(n+1,1);

[tPI, zPI] = ode45( ...
    @(tt,z) ode_PI_setpoint(tt,z,A,B,C,Kp,Ki, ...
                            td,dTzad,du_min,du_max), ...
    t,zPI0);

xPI  = zPI(:,1:n);
xiPI = zPI(:,end);

yPI_delta = (C*xPI')';
T_PI = T0 + yPI_delta;

uPI = zeros(size(tPI));

for k = 1:length(tPI)

    if tPI(k) >= td
        r = dTzad;
    else
        r = 0;
    end

    e = r - yPI_delta(k);

    u_unsat = Kp*e + Ki*xiPI(k);

    uPI(k) = max(min(u_unsat,du_max),du_min);
end

Gpal_PI = Gpal0 + uPI;

%% =========================================================
%  7. LQI З НАСИЧЕННЯМ ТА ANTI-WINDUP
%  =========================================================

zLQI0 = zeros(n+1,1);

[tLQI, zLQI] = ode45( ...
    @(tt,z) ode_LQI_setpoint(tt,z,A,B,C,Ka, ...
                             td,dTzad,du_min,du_max), ...
    t,zLQI0);

xLQI = zLQI(:,1:n);

yLQI_delta = (C*xLQI')';
T_LQI = T0 + yLQI_delta;

uLQI = zeros(size(tLQI));

for k = 1:length(tLQI)

    u_unsat = -Ka*zLQI(k,:)';

    uLQI(k) = max(min(u_unsat,du_max),du_min);
end

Gpal_LQI = Gpal0 + uLQI;

%% =========================================================
%  8. ГРАФІК ТЕМПЕРАТУРИ
%  =========================================================

figure;

plot(tPI,T_PI,'LineWidth',1.5);
hold on;

plot(tLQI,T_LQI,'LineWidth',1.5);

yline(Tzad_new,'--','T_{зад} = 355 °C');
xline(td,':','Зміна завдання');

grid on;

xlabel('Час, с');
ylabel('T_{3м}, °C');

title('Реакція PI та LQI на зміну заданої температури');

legend('PI','LQI','T_{зад}', ...
       '350 → 355 °C', ...
       'Location','best');

%% =========================================================
%  9. ГРАФІК ВИТРАТИ ПАЛИВНОГО ГАЗУ
%  =========================================================

figure;

plot(tPI,Gpal_PI,'LineWidth',1.5);
hold on;

plot(tLQI,Gpal_LQI,'LineWidth',1.5);

yline(Gpal_max,'--','Верхня межа');
yline(Gpal_min,'--','Нижня межа');
yline(Gpal0,':','Номінальне значення');

xline(td,':','Зміна завдання');

grid on;

xlabel('Час, с');
ylabel('G_{пал}, кг/с');

title('Зміна витрати паливного газу за зміни заданої температури');

legend('PI','LQI', ...
       'G_{пал,max}', ...
       'G_{пал,min}', ...
       'G_{пал0}', ...
       'Location','best');

%% =========================================================
%  10. ПОКАЗНИКИ ЯКОСТІ
%  =========================================================

idxPI  = tPI >= td;
idxLQI = tLQI >= td;

tPI_after  = tPI(idxPI);
tLQI_after = tLQI(idxLQI);

yPI_after  = yPI_delta(idxPI);
yLQI_after = yLQI_delta(idxLQI);

% stepinfo відносно зміни завдання на 5 °C
info_PI = stepinfo( ...
    yPI_after, ...
    tPI_after - td, ...
    dTzad, ...
    'SettlingTimeThreshold',0.02);

info_LQI = stepinfo( ...
    yLQI_after, ...
    tLQI_after - td, ...
    dTzad, ...
    'SettlingTimeThreshold',0.02);

tp_PI = info_PI.SettlingTime;
tp_LQI = info_LQI.SettlingTime;

sigma_PI = info_PI.Overshoot;
sigma_LQI = info_LQI.Overshoot;

ePI = dTzad - yPI_after;
eLQI = dTzad - yLQI_after;

e_static_PI = ePI(end);
e_static_LQI = eLQI(end);

IAE_PI = trapz(tPI_after,abs(ePI));
IAE_LQI = trapz(tLQI_after,abs(eLQI));

%% =========================================================
%  11. ВИВЕДЕННЯ РЕЗУЛЬТАТІВ
%  =========================================================

fprintf('\n');
fprintf('=====================================================\n');
fprintf(' ЗМІНА ЗАВДАННЯ: 350 -> 355 °C\n');
fprintf(' З НАСИЧЕННЯМ ТА ANTI-WINDUP\n');
fprintf('=====================================================\n');

fprintf('\nPI:\n');
fprintf('Час регулювання tp = %.2f с\n',tp_PI);
fprintf('Перерегулювання = %.2f %%\n',sigma_PI);
fprintf('Статична похибка = %.6f °C\n',e_static_PI);
fprintf('IAE = %.4f °C*с\n',IAE_PI);
fprintf('Gпал min = %.4f кг/с\n',min(Gpal_PI));
fprintf('Gпал max = %.4f кг/с\n',max(Gpal_PI));

fprintf('\nLQI:\n');
fprintf('Час регулювання tp = %.2f с\n',tp_LQI);
fprintf('Перерегулювання = %.2f %%\n',sigma_LQI);
fprintf('Статична похибка = %.6f °C\n',e_static_LQI);
fprintf('IAE = %.4f °C*с\n',IAE_LQI);
fprintf('Gпал min = %.4f кг/с\n',min(Gpal_LQI));
fprintf('Gпал max = %.4f кг/с\n',max(Gpal_LQI));

%% =========================================================
%  ЛОКАЛЬНІ ФУНКЦІЇ
%  =========================================================

function dz = ode_PI_setpoint( ...
    t,z,A,B,C,Kp,Ki, ...
    td,dTzad,du_min,du_max)

    n = size(A,1);

    x = z(1:n);
    xi = z(end);

    y = C*x;

    if t >= td
        r = dTzad;
    else
        r = 0;
    end

    e = r - y;

    u_unsat = Kp*e + Ki*xi;

    u = max(min(u_unsat,du_max),du_min);

    xdot = A*x + B*u;

    % Anti-windup
    if (u_unsat >= du_max && e > 0) || ...
       (u_unsat <= du_min && e < 0)

        xidot = 0;
    else
        xidot = e;
    end

    dz = [xdot; xidot];
end


function dz = ode_LQI_setpoint( ...
    t,z,A,B,C,Ka, ...
    td,dTzad,du_min,du_max)

    n = size(A,1);

    x = z(1:n);

    y = C*x;

    if t >= td
        r = dTzad;
    else
        r = 0;
    end

    e = r - y;

    u_unsat = -Ka*z;

    u = max(min(u_unsat,du_max),du_min);

    xdot = A*x + B*u;

    % Anti-windup
    if (u_unsat >= du_max && e > 0) || ...
       (u_unsat <= du_min && e < 0)

        xidot = 0;
    else
        xidot = e;
    end

    dz = [xdot; xidot];
end

