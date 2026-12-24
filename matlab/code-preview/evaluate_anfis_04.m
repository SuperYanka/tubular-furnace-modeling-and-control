% Code-only preview extracted from evaluate_anfis_04.mlx
% Original Live Script is authoritative. This preview has not been executed.

YpredN = evalfis( ...
    fisBest, ...
    XtestN);

Ypred = YpredN.*(ymax-ymin)+ymin;

MAE = mean(abs(Ytest-Ypred));

RMSE = sqrt( ...
    mean((Ytest-Ypred).^2));

SSres = sum((Ytest-Ypred).^2);

SStot = sum( ...
    (Ytest-mean(Ytest)).^2);

R2 = 1-SSres/SStot;


fprintf('MAE  = %.4f C\n',MAE);
fprintf('RMSE = %.4f C\n',RMSE);
fprintf('R2   = %.6f\n',R2);figure;

plot(Ytest, ...
    'LineWidth',1.5);

hold on;

plot(Ypred, ...
    '--', ...
    'LineWidth',1.5);

grid on;

xlabel('Номер спостереження');
ylabel('T_{3м}, °C');

legend( ...
    'Математична модель', ...
    'ANFIS');

title( ...
    'Порівняння розрахункової та прогнозованої температури');



figure;

scatter(Ytest,Ypred,25,'filled');

hold on;

lims = [
    min([Ytest;Ypred])
    max([Ytest;Ypred])
];

plot( ...
    lims, ...
    lims, ...
    'r--', ...
    'LineWidth',2);

grid on;

xlabel( ...
    'T_{3м} математичної моделі, °C');

ylabel( ...
    'T_{3м} ANFIS, °C');

title( ...
    'Відповідність результатів ANFIS');

axis equal;

error = Ytest-Ypred;

figure;

plot(error,'LineWidth',1.3);

yline(0,'--');

grid on;

xlabel('Номер спостереження');
ylabel('Похибка, °C');

title('Похибка прогнозування ANFIS');
