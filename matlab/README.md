# MATLAB / Simulink research files

The original Live Scripts and Simulink model were saved in MATLAB R2024a (verified from their embedded metadata). The calculations use MATLAB, Optimization Toolbox, Fuzzy Logic Toolbox, and Control System Toolbox. Simulink is needed for the exploratory block model.

## Numerical workflow

Use the `matlab/` directory as MATLAB's Current Folder. The original source files retain their original names and contents.

| Step | Script | Purpose |
| --- | --- | --- |
| 1 | [furnace_static.m](furnace_static.m) | Static energy-balance function for the radiant-convective furnace |
| 2 | [nominal_check_01.m](nominal_check_01.m) | Solve the energy balances at the nominal operating point |
| 3 | [generate_dataset_02.mlx](generate_dataset_02.mlx) | Generate 11 × 11 × 11 calculated operating points and static characteristics |
| 4 | [train_anfis_03.mlx](train_anfis_03.mlx) | Split and normalize the dataset, construct and train the Sugeno ANFIS |
| 5 | [evaluate_anfis_04.mlx](evaluate_anfis_04.mlx) | Evaluate the best validation model on the held-out test set |
| 6 | [section3_Gm_sensitivity.mlx](section3_Gm_sensitivity.mlx) | Study the sensitivity to feed mass flow |
| 7 | [section3_lqi_canonical.mlx](section3_lqi_canonical.mlx) | Construct the state-space model and synthesize LQI control |
| 8 | [section3_setpoint_saturation.mlx](section3_setpoint_saturation.mlx) | Compare PI/LQI tracking of a setpoint change |
| 9 | [section3_T1m_saturation.mlx](section3_T1m_saturation.mlx) | Compare PI/LQI responses to inlet-temperature disturbance |
| 10 | [section3_Gm_saturation.mlx](section3_Gm_saturation.mlx) | Compare PI/LQI responses to feed-flow disturbance |

The shipped [dataset.csv](dataset.csv) and [dataset.mat](dataset.mat) can be used directly; regeneration in Step 3 is optional and overwrites these files and the three exported figures.

Run the training Live Script before the evaluation Live Script **in the same MATLAB session**. The latter requires the trained validation-best model `fisBest` and the normalized test data and scaling parameters from the training script. A separate serialized FIS file was not supplied. Running training recreates it in the MATLAB workspace. The provided training script uses `rng(42)` and 100 epochs.

The saturation Live Scripts are the reference source for the reported PI/LQI comparison, rather than the exploratory Simulink layout.

## Dataset

The CSV contains 1,331 unique calculated operating points: a complete 11-level grid over each of the three input dimensions.

| Column | Meaning | Range |
| --- | --- | ---: |
| `Gpal` | Equivalent fuel thermal input (model coordinate) | 0.7–1.1 kg/s |
| `T1m` | Feed inlet temperature | 180–220 °C |
| `Gm` | Feed mass flow rate | 2.0–3.0 kg/s |
| `T3m` | Calculated outlet temperature (target) | 287.49–428.67 °C |

The data are calculated from the mathematical model, not measured plant observations. See the full thesis for the interpretation and limitations of the equivalent fuel coordinate.

## Source previews

[code-preview/](code-preview/) contains code-only, text-readable copies of the original Live Scripts so that the MATLAB code is visible directly on GitHub. Text headings and embedded outputs have not been included in these previews. Use the original `.mlx` files as the authoritative research scripts. The previews have not been executed as standalone scripts.

## Exploratory material

[experimental/](experimental/) preserves earlier modeling and controller-design work, including the [Simulink layout](experimental/pi_lqi_control_system.slx), transfer-function derivation, initial PID design, alternative state-space realization, and an earlier temperature-disturbance simulation.

The Simulink layout references workspace variables (`W`, `Kx`, `Ki`). Its state-feedback furnace subsystem currently routes the input directly to its outputs rather than containing a complete dynamic state model, so it is included for inspection as a work-in-progress diagram, **not** as a verified reproducible LQI simulation. Use the numerical comparison Live Scripts above for the thesis results.

## Українською

Основні розрахункові файли наведено у таблиці вище. Для повторення нейро-нечіткого моделювання можна використати вже збережений набір даних (1331 розрахунковий режим), після чого виконати навчання та оцінювання ANFIS в одній сесії MATLAB. Для порівняння PI та LQI використовуються сценарії зміни завдання і збурень з урахуванням обмеження керувальної дії. Оригінальні Live Scripts збережено без змін; каталог `code-preview/` містить лише текстові копії їхніх програмних фрагментів для перегляду на GitHub. Каталог `experimental/` містить проміжні моделі та незавершену схему Simulink, а не підтверджену відтворювану реалізацію LQI.
