% Code-only preview extracted from experimental/section3_pid.mlx
% Original Live Script is authoritative. This preview has not been executed.

num = [10115 7590 42];
den = [198062 159339 31709 344 0.96];

W = tf(num, den);

disp('Передатна функція об''єкта:');
W

figure;
step(W);
grid on;

title('Перехідна характеристика трубчастої печі');
xlabel('Час, с');
ylabel('\Delta T_{3м}, ^\circC');

Cpid = pidtune(W, 'PID');

disp('Параметри PID-регулятора:');
Cpid

Wcl_pid = feedback(Cpid * W, 1);

figure;
step(Wcl_pid);
grid on;

title('Перехідна характеристика замкненої системи з PID');
xlabel('Час, с');
ylabel('\Delta T_{3м}');

T0 = 350;          % початкова температура
dTzad = 5;         % зміна завдання
Tzad_new = T0 + dTzad;

t = 0:1:3000;

[y_delta, t] = step(dTzad * Wcl_pid, t);

T3m = T0 + y_delta;

figure;
plot(t, T3m, 'LineWidth', 1.5);
hold on;
yline(Tzad_new, '--', 'T_{зад} = 355 °C');

grid on;

xlabel('Час, с');
ylabel('T_{3м}, °C');
title('Регулювання температури мазуту системою з PI-регулятором');

legend('T_{3м}', 'T_{зад}', 'Location', 'best');

info_pid = stepinfo( ...
    y_delta, ...
    t, ...
    dTzad, ...
    'SettlingTimeThreshold', 0.02);

tp_pid = info_pid.SettlingTime;
sigma_pid = info_pid.Overshoot;

e_pid = dTzad - y_delta;

e_static_pid = e_pid(end);

IAE_pid = trapz(t, abs(e_pid));

DeltaTmax_pid = max(abs(e_pid));

fprintf('\n====================================\n');
fprintf('РЕЗУЛЬТАТИ PI-РЕГУЛЮВАННЯ\n');
fprintf('====================================\n');

fprintf('Kp = %.8f\n', Cpid.Kp);
fprintf('Ki = %.8f\n', Cpid.Ki);
fprintf('Kd = %.8f\n', Cpid.Kd);

fprintf('\n');

fprintf('Час регулювання tp = %.2f с\n', tp_pid);
fprintf('Перерегулювання = %.2f %%\n', sigma_pid);
fprintf('Статична похибка = %.6f °C\n', e_static_pid);
fprintf('IAE = %.4f °C*с\n', IAE_pid);
fprintf('Максимальна абсолютна похибка = %.4f °C\n', DeltaTmax_pid);
