% Code-only preview extracted from section3_lqi_canonical.mlx
% Original Live Script is authoritative. This preview has not been executed.

clear;
clc;
close all;




num = [10115 7590 42];
den = [198062 159339 31709 344 0.96];

W = tf(num, den);

disp('Передатна функція об''єкта:');
W





% Нормування коефіцієнтів передатної функції
a = den / den(1);
b = num / den(1);

% Коефіцієнти знаменника:
% p^4 + a2*p^3 + a3*p^2 + a4*p + a5

a3 = a(2);
a2 = a(3);
a1 = a(4);
a0 = a(5);

% Керована канонічна форма
A = [ 0    1    0    0;
      0    0    1    0;
      0    0    0    1;
     -a0  -a1  -a2  -a3 ];

B = [0;
     0;
     0;
     1];

% Чисельник:
% b(1)*p^2 + b(2)*p + b(3)
%
% Для цієї керованої канонічної форми:
C = [b(3) b(2) b(1) 0];

D = 0;


disp('Матриця A:');
disp(A);

disp('Матриця B:');
disp(B);

disp('Матриця C:');
disp(C);

disp('Матриця D:');
disp(D);





sys_can = ss(A,B,C,D);
W_check = tf(sys_can);

disp('Передатна функція, відновлена з канонічної моделі:');
W_check





eigA = eig(A);

disp('Власні значення матриці A:');
disp(eigA);





Co = ctrb(A,B);
rankCo = rank(Co);

fprintf('\nПорядок системи = %d\n', size(A,1));
fprintf('Ранг матриці керованості = %d\n', rankCo);





Ob = obsv(A,C);
rankOb = rank(Ob);

fprintf('Ранг матриці спостережуваності = %d\n', rankOb);





n = size(A,1);

% xI_dot = r - y

Aa = [A, zeros(n,1);
     -C, 0];

Ba = [B;
      0];

% Вхід заданого значення
Br = [zeros(n,1);
      1];





qy = 10;
qi = 1;

Qx = qy * (C' * C) + 1e-8 * eye(n);

Qa = blkdiag(Qx, qi);





R_values = [30000 50000 100000 200000 300000 ...
            400000 500000 700000 1000000];

T0 = 350;
dTzad = 5;
Tzad = T0 + dTzad;

t_test = 0:0.5:1500;
r_test = dTzad * ones(size(t_test));

fprintf('\n');
fprintf('=============================================================\n');
fprintf('      ПІДБІР ВАГОВОГО КОЕФІЦІЄНТА R ДЛЯ LQI\n');
fprintf('=============================================================\n');
fprintf(' R        tp, c      sigma, %%      IAE       max|dG|\n');
fprintf('-------------------------------------------------------------\n');

for i = 1:length(R_values)

    Rtest = R_values(i);

    Ka_test = lqr(Aa, Ba, Qa, Rtest);

    Acl_test = Aa - Ba * Ka_test;

    Caug = [C 0];

    sys_test = ss(Acl_test, Br, Caug, 0);

    [y_delta_test, t_out, xaug_test] = ...
        lsim(sys_test, r_test, t_test);

    u_delta_test = -(Ka_test * xaug_test')';

    info = stepinfo( ...
        y_delta_test, ...
        t_out, ...
        dTzad, ...
        'SettlingTimeThreshold', 0.02);

    e_test = dTzad - y_delta_test;

    IAE_test = trapz(t_out, abs(e_test));

    maxU = max(abs(u_delta_test));

    fprintf('%-8g %-10.2f %-12.2f %-10.2f %-10.4f\n', ...
        Rtest, ...
        info.SettlingTime, ...
        info.Overshoot, ...
        IAE_test, ...
        maxU);
end





qy = 10;
qi = 1;
R  = 1e6;

Qx = qy * (C' * C) + 1e-8 * eye(n);
Qa = blkdiag(Qx, qi);





Ka = lqr(Aa, Ba, Qa, R);

Kx = Ka(1:n);
Ki = Ka(end);

disp(' ');
disp('Остаточні коефіцієнти LQI:');

disp('Kx =');
disp(Kx);

disp('Ki =');
disp(Ki);





Acl = Aa - Ba * Ka;

eigAcl = eig(Acl);

disp('Власні значення замкненої системи:');
disp(eigAcl);





Caug = [C 0];

sys_lqi = ss(Acl, Br, Caug, 0);





T0 = 350;
dTzad = 5;
Tzad = 355;

t = 0:1:1500;

r = dTzad * ones(size(t));

[y_delta, t, xaug] = lsim(sys_lqi, r, t);

T3m = T0 + y_delta;





u_delta = -(Ka * xaug')';

Gpal0 = 0.9;

Gpal = Gpal0 + u_delta;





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

maxU_lqi = max(abs(u_delta));





fprintf('\n====================================\n');
fprintf('РЕЗУЛЬТАТИ LQI-РЕГУЛЮВАННЯ\n');
fprintf('====================================\n');

fprintf('Час регулювання tp = %.2f с\n', tp_lqi);
fprintf('Перерегулювання = %.2f %%\n', sigma_lqi);
fprintf('Статична похибка = %.6f °C\n', e_static_lqi);
fprintf('IAE = %.4f °C*с\n', IAE_lqi);

fprintf('\nМаксимальна зміна керування = %.6f кг/с\n', ...
    maxU_lqi);

fprintf('\nВитрата паливного газу:\n');
fprintf('Gпал min = %.4f кг/с\n', min(Gpal));
fprintf('Gпал max = %.4f кг/с\n', max(Gpal));
