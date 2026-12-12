# E2_medium - post-simulation calculation

Run on the group laptop (MATLAB R2026a + Webots R2025a, 3 Dec 2026, seed 1). Speeds: 2.5 rad/s, 0.20 m/s.
Raw data: `results.csv`, `results.txt`, screenshots.

## Per cell (from results.csv)
| Cell | Twist (deg) | Lateral (mm) | t_place (s) | Cycle (s) | Wait (s) | dx (mm) | dy (mm) | Position error sqrt(dx^2+dy^2) (mm) | Angle error (deg) |
|---|---|---|---|---|---|---|---|---|---|
| 1 | -2.4 | +4.4 | 13.888 | 12.160 | 4.96 | -0.0021 | +0.0032 | 0.0038 | 0.000 |
| 2 | +1.8 | -3.4 | 21.600 | 7.712 | 0.00 | -0.0006 | +0.0036 | 0.0036 | 0.000 |
| 3 | +1.6 | +5.0 | 29.184 | 7.584 | 0.02 | +0.0008 | +0.0023 | 0.0024 | 0.000 |
| 4 | +9.2 | -0.0 | 36.736 | 7.552 | 0.03 | -0.0004 | +0.0010 | 0.0011 | 0.000 |
| 5 | +4.8 | -0.9 | 44.112 | 7.376 | 0.13 | +0.0032 | -0.0010 | 0.0034 | 0.000 |
| 6 | +2.0 | -2.3 | 51.504 | 7.392 | 0.22 | +0.0034 | -0.0030 | 0.0045 | 0.000 |

Cell 1 includes the start-up wait, so the mean uses cells 2-6. Cycle(n) = t_place(n) - t_place(n-1),
e.g. cell 2: 21.600 - 13.888 = 7.712 s.

## Results
| Quantity | Working | Value | Target | Pass? |
|---|---|---|---|---|
| Mean cycle (cells 2-6) | (7.712 + 7.584 + 7.552 + 7.376 + 7.392) / 5 | **7.52 s** | <= 8.0 s | PASS |
| Throughput | 60 / 7.523 | **7.98 cells/min** | >= 7.5 | PASS |
| 6-cell layup | t_place(6) | 51.5 s | | |
| Max position error | max over cells | **0.0046 mm** | <= 0.5 mm | PASS |
| Max angle error | max over cells | **0.000 deg** | <= 0.5 deg | PASS |
| Incoming twist range | min .. max | -2.4 .. +9.2 deg | corrected | PASS |
| Joint tracking at place | max abs(q_meas - q_plan) | 0.114 deg | | |
| Calibration at HOME | from results.txt | pad error with D-H base yaw 0 = 0.003 mm, yaw 180 = 1019.910 mm -> using 0 deg (PASS, limit 2 mm) | < 2 mm | PASS |
| Collisions | from results.txt | 0 sample(s) with contact (0 of them at start-up, before HOME) -> PASS | 0 | PASS |

## Predicted vs measured
Predicted (`1_pre_simulation/04_cycle_time_prediction.md`): 7.37 s. Measured: 7.52 s. Difference: +0.15 s
(+2.1 %). The extra time is joint settling before vacuum on/off (within 0.002 rad) and short conveyor waits.
