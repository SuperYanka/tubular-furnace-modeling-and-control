% Code-only preview extracted from train_anfis_03.mlx
% Original Live Script is authoritative. This preview has not been executed.

clear;
clc;
close all;

load dataset.mat;

data = table2array(dataset);

% Для воспроизводимости разбиения
rng(42);

% Случайное перемешивание строк
idx = randperm(size(data,1));
data = data(idx,:);

N = size(data,1);

% Разбиение 70 / 15 / 15
Ntrain = round(0.70*N);
Nval   = round(0.15*N);

trainData = data(1:Ntrain,:);
valData   = data(Ntrain+1:Ntrain+Nval,:);
testData  = data(Ntrain+Nval+1:end,:);

fprintf('Total: %d\n',N);
fprintf('Train: %d\n',size(trainData,1));
fprintf('Validation: %d\n',size(valData,1));
fprintf('Test: %d\n',size(testData,1));

Xtrain = trainData(:,1:3);
Ytrain = trainData(:,4);

Xval = valData(:,1:3);
Yval = valData(:,4);

Xtest = testData(:,1:3);
Ytest = testData(:,4);

% Границы считаем только по train
xmin = min(Xtrain);
xmax = max(Xtrain);

ymin = min(Ytrain);
ymax = max(Ytrain);

XtrainN = (Xtrain - xmin) ./ (xmax - xmin);
XvalN   = (Xval   - xmin) ./ (xmax - xmin);
XtestN  = (Xtest  - xmin) ./ (xmax - xmin);

YtrainN = (Ytrain - ymin) ./ (ymax - ymin);
YvalN   = (Yval   - ymin) ./ (ymax - ymin);
YtestN  = (Ytest  - ymin) ./ (ymax - ymin);

genOpt = genfisOptions("GridPartition");

genOpt.NumMembershipFunctions = [2 2 2];

genOpt.InputMembershipFunctionType = ...
    ["gaussmf" "gaussmf" "gaussmf"];

fis0 = genfis(XtrainN,YtrainN,genOpt);

% fuzzyLogicDesigner(fis0)

clear;
clc;
close all;

load dataset.mat;

data = table2array(dataset);

rng(42);

idx = randperm(size(data,1));
data = data(idx,:);

N = size(data,1);

Ntrain = round(0.70*N);
Nval   = round(0.15*N);

trainData = data(1:Ntrain,:);
valData   = data(Ntrain+1:Ntrain+Nval,:);
testData  = data(Ntrain+Nval+1:end,:);

fprintf('Total: %d\n', N);
fprintf('Train: %d\n', size(trainData,1));
fprintf('Validation: %d\n', size(valData,1));
fprintf('Test: %d\n', size(testData,1));

Xtrain = trainData(:,1:3);
Ytrain = trainData(:,4);

Xval = valData(:,1:3);
Yval = valData(:,4);

Xtest = testData(:,1:3);
Ytest = testData(:,4);

% Нормализация по обучающей выборке
xmin = min(Xtrain);
xmax = max(Xtrain);

ymin = min(Ytrain);
ymax = max(Ytrain);

XtrainN = (Xtrain-xmin)./(xmax-xmin);
XvalN   = (Xval-xmin)./(xmax-xmin);
XtestN  = (Xtest-xmin)./(xmax-xmin);

YtrainN = (Ytrain-ymin)./(ymax-ymin);
YvalN   = (Yval-ymin)./(ymax-ymin);
YtestN  = (Ytest-ymin)./(ymax-ymin);

% Формирование начальной Sugeno FIS
genOpt = genfisOptions("GridPartition");

genOpt.NumMembershipFunctions = [2 2 2];

genOpt.InputMembershipFunctionType = ...
    ["gaussmf" "gaussmf" "gaussmf"];

genOpt.OutputMembershipFunctionType = "linear";

fis0 = genfis(XtrainN,YtrainN,genOpt);

fprintf('\nInitial FIS\n');
fprintf('Inputs: %d\n',numel(fis0.Inputs));
fprintf('Rules: %d\n',numel(fis0.Rules));

figure;

[x1,mf1] = plotmf(fis0,"input",1);

plot(x1,mf1,'LineWidth',2);

grid on;

xlabel('Нормалізована витрата паливного газу');
ylabel('Ступінь належності');

title('Початкові функції належності G_{пал}');

legend('MF1','MF2');

figure;

[x2,mf2] = plotmf(fis0,"input",2);

plot(x2,mf2,'LineWidth',2);

grid on;

xlabel('Нормалізована температура T_{1м}');
ylabel('Ступінь належності');

title('Початкові функції належності T_{1м}');

legend('MF1','MF2');

figure;

[x3,mf3] = plotmf(fis0,"input",3);

plot(x3,mf3,'LineWidth',2);

grid on;

xlabel('Нормалізована витрата мазуту');
ylabel('Ступінь належності');

title('Початкові функції належності G_m');

legend('MF1','MF2');

trainANFIS = [XtrainN YtrainN];
valANFIS   = [XvalN YvalN];

opt = anfisOptions( ...
    InitialFIS=fis0, ...
    EpochNumber=100);

opt.ValidationData = valANFIS;

opt.DisplayANFISInformation = 1;
opt.DisplayErrorValues = 1;
opt.DisplayStepSize = 0;
opt.DisplayFinalResults = 1;

[fisTrained,trainError,stepSize,fisBest,valError] = ...
    anfis(trainANFIS,opt);

figure;

plot(trainError,'LineWidth',2);
hold on;

plot(valError,'LineWidth',2);

grid on;

xlabel('Епоха');
ylabel('RMSE');

legend( ...
    'Навчальна вибірка', ...
    'Перевірочна вибірка');

title('Процес навчання ANFIS');

