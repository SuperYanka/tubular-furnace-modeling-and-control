% Code-only preview extracted from experimental/section3_lqi.mlx
% Original Live Script is authoritative. This preview has not been executed.

clear;
clc;
close all;


num = [10115 7590 42];
den = [198062 159339 31709 344 0.96];

W = tf(num, den);


sys_ss = ss(W);

A = sys_ss.A;
B = sys_ss.B;
C = sys_ss.C;
D = sys_ss.D;

disp('Матриця A:');
disp(A);

disp('Матриця B:');
disp(B);

disp('Матриця C:');
disp(C);

disp('Матриця D:');
disp(D);


eigA = eig(A);

disp('Власні значення матриці A:');
disp(eigA);


Co = ctrb(A,B);
rankCo = rank(Co);

fprintf('Порядок системи = %d\n', size(A,1));
fprintf('Ранг матриці керованості = %d\n', rankCo);


Ob = obsv(A,C);
rankOb = rank(Ob);

fprintf('Ранг матриці спостережуваності = %d\n', rankOb);


clear;
clc;
close all;


num = [10115 7590 42];
den = [198062 159339 31709 344 0.96];

W = tf(num, den);


sys = ss(W);

A = sys.A;
B = sys.B;
C = sys.C;
D = sys.D;

n = size(A,1);


% xI_dot = r - y

Aa = [A, zeros(n,1);
     -C, 0];

Ba = [B;
      0];

% Канал завдання температури
Br = [zeros(n,1);
      1];




%% Порівняння різних значень R

qy = 10;
qi = 1;

Qx = qy * (C' * C) + 1e-8 * eye(n);
Qa = blkdiag(Qx, qi);

R_values = [30000 50000 100000 200000 300000 400000 500000 700000 1000000];

T0 = 350;
dTzad = 5;
Tzad = 355;

t = 0:0.5:1500;
r = dTzad * ones(size(t));

fprintf('\n');
fprintf('=============================================================\n');
fprintf('      ПІДБІР ВАГОВОГО КОЕФІЦІЄНТА R ДЛЯ LQI\n');
fprintf('=============================================================\n');
fprintf(' R        tp, c      sigma, %%      IAE       max|dG|\n');
fprintf('-------------------------------------------------------------\n');

for i = 1:length(R_values)

    R = R_values(i);

    %% LQI
    Ka = lqr(Aa, Ba, Qa, R);

    Acl = Aa - Ba * Ka;

    Caug = [C 0];

    sys_lqi = ss(Acl, Br, Caug, 0);

    %% Моделювання
    [y_delta, t_out, xaug] = lsim(sys_lqi, r, t);

    %% Керувальна дія
    u_delta = -(Ka * xaug')';

    %% Показники
    info = stepinfo( ...
        y_delta, ...
        t_out, ...
        dTzad, ...
        'SettlingTimeThreshold', 0.02);

    e = dTzad - y_delta;

    IAE = trapz(t_out, abs(e));

    maxU = max(abs(u_delta));

    fprintf('%-8g %-10.2f %-12.2f %-10.2f %-10.4f\n', ...
        R, ...
        info.SettlingTime, ...
        info.Overshoot, ...
        IAE, ...
        maxU);
end



% Штраф за похибку вихідної температури
qy = 10;

% Штраф за інтегральну похибку
qi = 1;

% Штраф за керувальну дію
R  = 1e6;

% Формуємо Q для розширеної системи
Qx = qy * (C' * C) + 1e-8 * eye(n);

Qa = blkdiag(Qx, qi);


Ka = lqr(Aa, Ba, Qa, R);

Kx = Ka(1:n);
Ki = Ka(end);

disp('Kx =');
disp(Kx);

disp('Ki =');
disp(Ki);


Acl = Aa - Ba * Ka;

eigAcl = eig(Acl);

disp('Власні значення замкненої системи:');
disp(eigAcl);


Caug = [C 0];
Daug = 0;

sys_lqi = ss(Acl, Br, Caug, Daug);


T0 = 350;
dTzad = 5;
Tzad = T0 + dTzad;

t = 0:1:1500;

r = dTzad * ones(size(t));

[y_delta, t, xaug] = lsim(sys_lqi, r, t);

T3m = T0 + y_delta;


u_delta = -(Ka * xaug')';


figure;

plot(t, T3m, 'LineWidth', 1.5);
hold on;

yline(Tzad, '--', 'T_{зад} = 355 °C');

grid on;
xlabel('Час, с');
ylabel('T_{3м}, °C');

title('Регулювання температури мазуту системою з LQI-регулятором');

legend('T_{3м}', 'T_{зад}', 'Location', 'best');


figure;

plot(t, u_delta, 'LineWidth', 1.5);

grid on;
xlabel('Час, с');
ylabel('\Delta G_{пал}');

title('Зміна керувальної дії LQI-регулятора');



Gpal0 = 0.9;

Gpal = Gpal0 + u_delta;




figure;

plot(t, Gpal, 'LineWidth', 1.5);
hold on;

yline(1.1, '--', 'Верхня межа');
yline(0.7, '--', 'Нижня межа');
yline(Gpal0, ':', 'Номінальне значення');

grid on;

xlabel('Час, с');
ylabel('G_{пал}, кг/с');

title('Зміна витрати паливного газу в системі з LQI-регулятором');

legend('G_{пал}', ...
       'G_{пал,max}', ...
       'G_{пал,min}', ...
       'G_{пал0}', ...
       'Location', 'best');

fprintf('\nВитрата паливного газу:\n');
fprintf('Gпал min = %.4f кг/с\n', min(Gpal));
fprintf('Gпал max = %.4f кг/с\n', max(Gpal));

info_lqi = stepinfo( ...
    y_delta, ...
    t, ...
    dTzad, ...
    'SettlingTimeThreshold', 0.02);

tp_lqi = info_lqi.SettlingTime;
sigma_lqi = info_lqi.Overshoot;

e_lqi = dTzad - y_delta;

e_static_lqi = e_lqi(end);

IAE_lqi = trapz(t, abs(e_lqi));

fprintf('\n====================================\n');
fprintf('РЕЗУЛЬТАТИ LQI-РЕГУЛЮВАННЯ\n');
fprintf('====================================\n');

fprintf('Час регулювання tp = %.2f с\n', tp_lqi);
fprintf('Перерегулювання = %.2f %%\n', sigma_lqi);
fprintf('Статична похибка = %.6f °C\n', e_static_lqi);
fprintf('IAE = %.4f °C*с\n', IAE_lqi);

fprintf('\nМаксимальна зміна керування = %.6f\n', max(abs(u_delta)));
