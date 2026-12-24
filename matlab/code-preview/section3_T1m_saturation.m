% Code-only preview extracted from section3_T1m_saturation.mlx
% Original Live Script is authoritative. This preview has not been executed.

clear;
clc;
close all;

%% =========================================================
%  1. КЕРОВАНА КАНОНІЧНА МОДЕЛЬ
%  =========================================================

num_u = [10115 7590 42];
den   = [198062 159339 31709 344 0.96];

a = den / den(1);
b = num_u / den(1);

A = [0     1     0     0;
     0     0     1     0;
     0     0     0     1;
    -a(5) -a(4) -a(3) -a(2)];

B = [0; 0; 0; 1];

C = [b(3) b(2) b(1) 0];

n = size(A,1);


%% =========================================================
%  2. СКОРИГОВАНИЙ КАНАЛ T1м -> T3м
%  =========================================================

Wu = tf(num_u, den);

num_d = [1000 798.63636 155.13636 0.8];
Wd = tf(num_d, den);

% Спільна MIMO-модель
sys_mimo = minreal(ss([Wu Wd]));

Am = sys_mimo.A;
Bm = sys_mimo.B;
Cm = sys_mimo.C;

% Перехід до нашої канонічної форми
Co_m   = ctrb(Am, Bm(:,1));
Co_can = ctrb(A, B);

T = Co_m / Co_can;

Bd = T \ Bm(:,2);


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

Ba = [B; 0];

qy = 10;
qi = 1;
R = 1e6;

Qx = qy * (C' * C) + 1e-8 * eye(n);
Qa = blkdiag(Qx, qi);

Ka = lqr(Aa, Ba, Qa, R);

Kx = Ka(1:n);
KI = Ka(end);


%% =========================================================
%  5. ПАРАМЕТРИ ЕКСПЕРИМЕНТУ
%  =========================================================

Tzad = 350;

td = 300;             % момент збурення, с
Tend = 2000;
dt = 0.1;

t = (0:dt:Tend)';

% T1м: 200 -> 190 °C
dT1 = -10;

% Номінальна витрата палива
Gpal0 = 0.9;

% Обмеження абсолютної витрати
Gpal_min = 0.7;
Gpal_max = 1.1;

% Обмеження у відхиленнях
du_min = Gpal_min - Gpal0;   % -0.2
du_max = Gpal_max - Gpal0;   %  0.2


%% =========================================================
%  6. PI З НАСИЧЕННЯМ
%  =========================================================

% Стан:
% zPI = [x1 x2 x3 x4 integral_error]

zPI0 = zeros(n+1,1);

[tPI, zPI] = ode45( ...
    @(tt,z) ode_PI(tt,z,A,B,Bd,C,Kp,Ki, ...
                   td,dT1,du_min,du_max), ...
    t, zPI0);

xPI = zPI(:,1:n);
intPI = zPI(:,end);

yPI_delta = (C*xPI')';

T_PI = Tzad + yPI_delta;

% Відновлюємо керувальну дію
uPI = zeros(size(tPI));

for k = 1:length(tPI)

    e = -yPI_delta(k);

    u_unsat = Kp*e + Ki*intPI(k);

    uPI(k) = max(min(u_unsat,du_max),du_min);
end

Gpal_PI = Gpal0 + uPI;


%% =========================================================
%  7. LQI З НАСИЧЕННЯМ
%  =========================================================

% Стан:
% zLQI = [x1 x2 x3 x4 integral_error]

zLQI0 = zeros(n+1,1);

[tLQI, zLQI] = ode45( ...
    @(tt,z) ode_LQI(tt,z,A,B,Bd,C,Ka, ...
                    td,dT1,du_min,du_max), ...
    t, zLQI0);

xLQI = zLQI(:,1:n);

yLQI_delta = (C*xLQI')';

T_LQI = Tzad + yLQI_delta;

uLQI = zeros(size(tLQI));

for k = 1:length(tLQI)

    u_unsat = -Ka*zLQI(k,:)';

    uLQI(k) = max(min(u_unsat,du_max),du_min);
end

Gpal_LQI = Gpal0 + uLQI;


%% =========================================================
%  8. СПІЛЬНИЙ ГРАФІК ТЕМПЕРАТУРИ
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

title('Реакція систем керування на зміну температури мазуту на вході');

legend('PI','LQI','T_{зад}', ...
       'T_{1м}: 200 → 190 °C', ...
       'Location','best');


%% =========================================================
%  9. ГРАФІК КЕРУВАЛЬНИХ ДІЙ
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

title('Керувальні дії PI та LQI за зміни T_{1м}');

legend('PI','LQI', ...
       'G_{пал,max}', ...
       'G_{пал,min}', ...
       'G_{пал0}', ...
       'Location','best');


%% =========================================================
%  10. ПОКАЗНИКИ ЯКОСТІ
%  =========================================================

idxPI = tPI >= td;
idxLQI = tLQI >= td;

ePI  = Tzad - T_PI(idxPI);
eLQI = Tzad - T_LQI(idxLQI);

tPI_after  = tPI(idxPI);
tLQI_after = tLQI(idxLQI);

DeltaTmax_PI  = max(abs(ePI));
DeltaTmax_LQI = max(abs(eLQI));

IAE_PI  = trapz(tPI_after,abs(ePI));
IAE_LQI = trapz(tLQI_after,abs(eLQI));

tol = 0.1;

trec_PI = recoveryTime(tPI_after,ePI,tol) - td;
trec_LQI = recoveryTime(tLQI_after,eLQI,tol) - td;


fprintf('\n============================================\n');
fprintf(' T1м: 200 -> 190 °C З НАСИЧЕННЯМ\n');
fprintf('============================================\n');

fprintf('\nPI:\n');
fprintf('DeltaTmax = %.4f °C\n',DeltaTmax_PI);
fprintf('Час відновлення = %.2f с\n',trec_PI);
fprintf('IAE = %.4f °C*с\n',IAE_PI);
fprintf('Gпал min = %.4f кг/с\n',min(Gpal_PI));
fprintf('Gпал max = %.4f кг/с\n',max(Gpal_PI));

fprintf('\nLQI:\n');
fprintf('DeltaTmax = %.4f °C\n',DeltaTmax_LQI);
fprintf('Час відновлення = %.2f с\n',trec_LQI);
fprintf('IAE = %.4f °C*с\n',IAE_LQI);
fprintf('Gпал min = %.4f кг/с\n',min(Gpal_LQI));
fprintf('Gпал max = %.4f кг/с\n',max(Gpal_LQI));


%% =========================================================
%  ЛОКАЛЬНІ ФУНКЦІЇ
%  =========================================================

function dz = ode_PI(t,z,A,B,Bd,C,Kp,Ki, ...
                     td,dT1,du_min,du_max)

    n = size(A,1);

    x = z(1:n);
    xi = z(end);

    y = C*x;

    % Незмінне завдання: r = 0 у відхиленнях
    e = -y;

    u_unsat = Kp*e + Ki*xi;

    u = max(min(u_unsat,du_max),du_min);

    if t >= td
        d = dT1;
    else
        d = 0;
    end

    xdot = A*x + B*u + Bd*d;

    % Anti-windup: умовне інтегрування

    if (u_unsat >= du_max && e > 0) || ...
       (u_unsat <= du_min && e < 0)
    
        xidot = 0;
    
    else
        xidot = e;
    end

    dz = [xdot; xidot];
end


function dz = ode_LQI(t,z,A,B,Bd,C,Ka, ...
                      td,dT1,du_min,du_max)

    n = size(A,1);

    x = z(1:n);

    y = C*x;

    u_unsat = -Ka*z;

    u = max(min(u_unsat,du_max),du_min);

    if t >= td
        d = dT1;
    else
        d = 0;
    end

    xdot = A*x + B*u + Bd*d;

    % Інтеграл похибки
    e = -y;

    % Anti-windup
    if (u_unsat >= du_max && e > 0) || ...
       (u_unsat <= du_min && e < 0)
    
        xidot = 0;
    else
        xidot = e;
    end

    dz = [xdot; xidot];
end


function tr = recoveryTime(t,e,tol)

    outside = find(abs(e)>tol);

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
