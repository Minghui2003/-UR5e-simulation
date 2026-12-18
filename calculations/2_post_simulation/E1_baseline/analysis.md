# E1_baseline - post-simulation calculation

Run on the group laptop (MATLAB R2026a + Webots R2025a, 12 Dec 2026, seed 1). Speeds: 1.5 rad/s, 0.10 m/s.
Raw data: `results.csv`, `results.txt`, screenshots.

## Per cell (from results.csv)
| Cell | Twist (deg) | Lateral (mm) | t_place (s) | Cycle (s) | Wait (s) | dx (mm) | dy (mm) | Position error sqrt(dx^2+dy^2) (mm) | Angle error (deg) |
|---|---|---|---|---|---|---|---|---|---|
| 1 | -2.4 | +4.4 | 19.840 | 17.456 | 4.96 | -0.0003 | +0.0005 | 0.0006 | 0.000 |
| 2 | +1.8 | -3.4 | 33.344 | 13.504 | 0.00 | -0.0005 | +0.0003 | 0.0006 | 0.000 |
| 3 | +1.6 | +5.0 | 46.624 | 13.280 | 0.00 | -0.0008 | -0.0001 | 0.0008 | 0.000 |
| 4 | +9.2 | -0.0 | 59.680 | 13.056 | 0.00 | +0.0012 | +0.0006 | 0.0013 | 0.000 |
| 5 | +4.8 | -0.9 | 72.384 | 12.704 | 0.00 | +0.0005 | -0.0001 | 0.0005 | 0.000 |
| 6 | +2.0 | -2.3 | 84.976 | 12.592 | 0.00 | -0.0000 | -0.0005 | 0.0005 | 0.000 |

Cell 1 includes the start-up wait, so the mean uses cells 2-6. Cycle(n) = t_place(n) - t_place(n-1),
e.g. cell 2: 33.344 - 19.840 = 13.504 s.

## Results
| Quantity | Working | Value | Target | Pass? |
|---|---|---|---|---|
| Mean cycle (cells 2-6) | (13.504 + 13.280 + 13.056 + 12.704 + 12.592) / 5 | **13.03 s** | <= 8.0 s | no (slow reference) |
| Throughput | 60 / 13.027 | **4.61 cells/min** | >= 7.5 | no |
| 6-cell layup | t_place(6) | 85.0 s | | |
| Max position error | max over cells | **0.0013 mm** | <= 0.5 mm | PASS |
| Max angle error | max over cells | **0.000 deg** | <= 0.5 deg | PASS |
| Incoming twist range | min .. max | -2.4 .. +9.2 deg | corrected | PASS |
| Joint tracking at place | max abs(q_meas - q_plan) | 0.078 deg | | |
| Calibration at HOME | from results.txt | pad error with D-H base yaw 0 = 0.003 mm, yaw 180 = 1019.916 mm -> using 0 deg (PASS, limit 2 mm) | < 2 mm | PASS |
| Collisions | from results.txt | 0 sample(s) with contact (0 of them at start-up, before HOME) -> PASS | 0 | PASS |

## Predicted vs measured
Predicted (`1_pre_simulation/04_cycle_time_prediction.md`): 12.94 s. Measured: 13.03 s. Difference: +0.09 s
(+0.7 %). The extra time is joint settling before vacuum on/off (within 0.002 rad) and short conveyor waits.
