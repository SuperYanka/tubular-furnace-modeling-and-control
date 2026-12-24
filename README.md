# Modeling and Control of a Tubular Furnace for Vacuum Distillation

**Master's thesis project — Igor Sikorsky Kyiv Polytechnic Institute (KPI), 2026**

[English](#english) · [Українська](#українська) · [Thesis (PDF)](docs/masters_thesis_full_ua.pdf) · [Presentation (PDF)](docs/masters_thesis_presentation_ua.pdf)

`MATLAB` · `Simulink` · `ANFIS` · `PI` · `LQI` · `TIA Portal` · `Siemens S7-1200` · `WinCC`

## English

### Overview

This project investigates the modeling and automatic outlet-temperature control of a radiant-convective tubular furnace used to heat fuel oil before vacuum distillation and lubricating fraction separation.

The research extends a [previous bachelor's thesis project](https://github.com/SuperYanka/vacuum-distillation-control-system) by refining the thermal model, including feed flow as a disturbance, developing a neuro-fuzzy approximation, comparing PI and LQI control, and implementing a PLC/HMI automation prototype.

### Technological process and control objective

The feed passes through heat exchangers and a tubular furnace before entering the vacuum column. The controlled variable is the fuel oil temperature at the furnace outlet, with a nominal setpoint of **350 °C**.

![Vacuum distillation process and operating parameters](images/process_scheme.png)

The physical model incorporates the thermal behavior of the convection and radiation sections. Its input variables are an equivalent fuel thermal input, feed inlet temperature, and feed mass flow rate. The output is the furnace outlet temperature.

The equivalent fuel input is a modeling coordinate with defined limitations, rather than a calibrated industrial fuel flow measurement.

![Refined heat balance model and nominal operating point](images/physical_model.png)

### Neuro-fuzzy modeling (ANFIS)

A first-order Sugeno Adaptive Neuro-Fuzzy Inference System (ANFIS) approximates the steady-state outlet temperature predicted by the physical model.

| Parameter | Value |
| --- | --- |
| Input variables | 3 |
| Gaussian membership functions per input | 2 |
| Fuzzy rules | 8 |
| Trainable parameters | 44 |
| Calculated operating points | 1,331 (11 × 11 × 11) |
| Train / validation / test samples | 932 / 200 / 199 |
| Hybrid training | 100 epochs |

![ANFIS architecture and training performance](images/anfis_training.png)

#### Test-set accuracy

| Metric | Result |
| --- | ---: |
| MAE | 0.0227 °C |
| RMSE | 0.0259 °C |
| R² | 0.999999 |

![ANFIS predictions and test errors](images/anfis_validation.png)

These metrics describe approximation of **calculated model data** in the studied operating range, not validation against measurements from an operating industrial furnace.

### Control system design: PI vs LQI

Two controllers were designed and evaluated through MATLAB/Simulink simulations:

- **PI (Proportional–Integral)** — baseline temperature-feedback control.
- **LQI (Linear Quadratic Integral)** — optimal state-feedback control with integral action.

For a setpoint change from 350 to 355 °C:

| Metric | PI | LQI |
| --- | ---: | ---: |
| Settling time, s | 495.73 | 374.41 |
| Overshoot, % | 5.16 | 3.49 |
| Steady-state error, °C | ≈ 0 | ≈ 0 |
| IAE, °C·s | 437.17 | 530.39 |

![Setpoint tracking comparison](images/controller_setpoint.png)

Under the two studied disturbance scenarios:

| Scenario | PI IAE, °C·s | LQI IAE, °C·s | LQI reduction |
| --- | ---: | ---: | ---: |
| Inlet temperature: 200 → 190 °C | 533.62 | 277.88 | 47.9% |
| Feed flow: 2.5 → 2.6 kg/s | 366.58 | 161.47 | 56.0% |

![Inlet temperature and feed flow disturbance responses](images/controller_disturbances.png)

LQI provided faster temperature recovery and smaller deviations under the tested disturbances. For setpoint tracking, it settled 24.5% faster but had a 21.3% higher IAE than PI. These results demonstrate a trade-off rather than a universal advantage of either controller.

### PLC and operator interface

A software automation prototype was developed using:

- Siemens SIMATIC S7-1200 CPU 1214C;
- Siemens SIMATIC HMI KTP700 Basic PN;
- TIA Portal and WinCC;
- PI temperature regulation, AUTO/MANUAL modes and analog signal scaling;
- temperature, flow, flame and air-supply protection logic.

The normal and emergency operating modes were checked in S7-PLCSIM and WinCC Runtime Simulator.

![HMI prototype in normal and emergency modes](images/plc_hmi.png)

The implemented PLC controller is **PI**. LQI was evaluated in simulation; its practical implementation requires state estimation. The prototype is intended for academic research and is not a validated industrial safety system.

### Results and future work

- A refined multi-input physical furnace model.
- A trained neuro-fuzzy approximation of its steady-state behavior.
- A quantitative PI/LQI comparison for setpoint and disturbance scenarios.
- A simulated PLC/HMI automation prototype and an automation scheme.

Further work includes fuel-input calibration, validation against industrial data, and LQI implementation with a state estimator.

The thesis also contains a startup concept, **«Піч.Детектив»**, for local analysis of furnace temperature deviations using archived process data.

### Tools and methods

MATLAB / Simulink · Fuzzy Logic Toolbox · Control System Toolbox · Heat balances · Numerical modeling · ANFIS · PI / LQI · Siemens TIA Portal · S7-PLCSIM · WinCC

---

## Українська

### Про проєкт

**Тема магістерської дисертації:** «Автоматизація технологічного процесу вакуумної перегонки мазуту для розділення оливних фракцій».

Мета дослідження — удосконалення математичного опису нагрівання мазуту в радіаційно-конвективній трубчастій печі та дослідження можливостей підвищення якості автоматичного регулювання температури мазуту на виході печі.

Робота є розвитком [бакалаврського проєкту](https://github.com/SuperYanka/vacuum-distillation-control-system).

### Математичне та нейро-нечітке моделювання

Уточнено балансну модель печі з урахуванням конвективної та радіаційної зон теплообміну. Враховано зміну температури й масової витрати мазуту на вході, а тепловий вплив палива описано еквівалентною координатою з визначеними обмеженнями. Номінальна температура мазуту на виході печі — 350 °C.

Для апроксимації статичних характеристик фізико-математичної моделі побудовано ANFIS типу Сугено першого порядку. Навчання виконано на розрахункових даних: 1 331 режим (932 / 200 / 199 спостережень для навчання, перевірки й тестування), 3 входи, 8 правил, 44 параметри, 100 епох.

Оцінки на тестовій вибірці:

| Показник | Значення |
| --- | ---: |
| MAE | 0,0227 °C |
| RMSE | 0,0259 °C |
| R² | 0,999999 |

Наведені показники характеризують точність апроксимації розрахункової фізико-математичної моделі, а не похибку за даними реальної промислової печі.

[Структура й навчання ANFIS](images/anfis_training.png) · [Результати тестування](images/anfis_validation.png)

### Дослідження PI- та LQI-регулювання

Для зміни завдання з 350 до 355 °C час регулювання LQI менший на 24,5%, проте інтегральна абсолютна похибка (IAE) вища на 21,3% порівняно з PI. За збурень температури мазуту на вході (200 → 190 °C) та його витрати (2,5 → 2,6 кг/с) IAE для LQI зменшується відповідно на 47,9% і 56,0%.

[Зміна завдання](images/controller_setpoint.png) · [Дія збурень](images/controller_disturbances.png)

### Програмно-технічна реалізація

Розроблено програмний макет системи автоматизації на базі Siemens SIMATIC S7-1200 CPU 1214C та операторської панелі KTP700 Basic PN. Реалізовано PI-регулювання, режими AUTO/MANUAL, масштабування аналогових сигналів, технологічні захисти та HMI. Перевірку виконано в S7-PLCSIM і WinCC Runtime Simulator.

[Операторський інтерфейс](images/plc_hmi.png) · [Схема автоматизації (А1)](docs/automation_scheme_A1.pdf)

LQI досліджено в імітаційному середовищі, але не реалізовано на ПЛК. Для подальшого впровадження необхідне оцінювання станів та перевірка за промисловими даними.

У дисертації також розглянуто стартап-концепцію «Піч.Детектив» — застосунок локального аналізу температурних відхилень за архівними даними печі.

---

## Repository contents / Матеріали проєкту

| File | Contents |
| --- | --- |
| [Full master's thesis (UA)](docs/masters_thesis_full_ua.pdf) | Research, methods, results and appendices with MATLAB code excerpts |
| [Defense presentation (UA)](docs/masters_thesis_presentation_ua.pdf) | Presentation of the research |
| [Automation scheme (A1)](docs/automation_scheme_A1.pdf) | Detailed automation drawing |
| [Figures](images/) | Selected figures and screenshots from the defense presentation |

The PDFs include the research documentation and code excerpts. Original editable MATLAB/Simulink and TIA Portal project files are not included in this version.

## Author

Yanina Kostiv / Яніна Костів — master's thesis, Igor Sikorsky Kyiv Polytechnic Institute, 2026.

[Back to top](#modeling-and-control-of-a-tubular-furnace-for-vacuum-distillation)
