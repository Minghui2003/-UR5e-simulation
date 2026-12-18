# E3_twist30 - post-simulation calculation

Run on the group laptop (MATLAB R2026a + Webots R2025a, 12 Dec 2026, seed 1). Speeds: 2.5 rad/s, 0.20 m/s, twist +-30 deg.
Raw data: `results.csv`, `results.txt`, screenshots, video `E3_twist30_layup.mp4`.

## Per cell (from results.csv)
| Cell | Twist (deg) | Lateral (mm) | t_place (s) | Cycle (s) | Wait (s) | dx (mm) | dy (mm) | Position error sqrt(dx^2+dy^2) (mm) | Angle error (deg) |
|---|---|---|---|---|---|---|---|---|---|
| 1 | -7.3 | +4.4 | 13.808 | 12.080 | 4.94 | -0.0014 | +0.0017 | 0.0022 | 0.000 |
| 2 | +5.5 | -3.4 | 21.520 | 7.712 | 0.00 | -0.0012 | +0.0048 | 0.0049 | 0.000 |
| 3 | +4.8 | +5.0 | 29.088 | 7.568 | 0.00 | +0.0003 | +0.0034 | 0.0034 | 0.000 |
| 4 | +27.6 | -0.0 | 36.624 | 7.536 | 0.02 | -0.0012 | +0.0078 | 0.0079 | 0.000 |
| 5 | +14.4 | -0.9 | 44.000 | 7.376 | 0.11 | +0.0021 | +0.0025 | 0.0033 | 0.000 |
| 6 | +5.9 | -2.3 | 51.376 | 7.376 | 0.21 | +0.0029 | -0.0017 | 0.0034 | 0.000 |

Cell 1 includes the start-up wait, so the mean uses cells 2-6. Cycle(n) = t_place(n) - t_place(n-1),
e.g. cell 2: 21.520 - 13.808 = 7.712 s.

## Results
| Quantity | Working | Value | Target | Pass? |
|---|---|---|---|---|
| Mean cycle (cells 2-6) | (7.712 + 7.568 + 7.536 + 7.376 + 7.376) / 5 | **7.51 s** | <= 8.0 s | PASS |
| Throughput | 60 / 7.514 | **7.99 cells/min** | >= 7.5 | PASS |
| 6-cell layup | t_place(6) | 51.4 s | | |
| Max position error | max over cells | **0.0079 mm** | <= 0.5 mm | PASS |
| Max angle error | max over cells | **0.000 deg** | <= 0.5 deg | PASS |
| Incoming twist range | min .. max | -7.3 .. +27.6 deg | corrected | PASS |
| Joint tracking at place | max abs(q_meas - q_plan) | 0.114 deg | | |
| Calibration at HOME | from results.txt | pad error with D-H base yaw 0 = 0.003 mm, yaw 180 = 1019.910 mm -> using 0 deg (PASS, limit 2 mm) | < 2 mm | PASS |
| Collisions | from results.txt | 0 sample(s) with contact (0 of them at start-up, before HOME) -> PASS | 0 | PASS |

## Predicted vs measured
Predicted (`1_pre_simulation/04_cycle_time_prediction.md`): 7.37 s. Measured: 7.51 s. Difference: +0.14 s
(+1.9 %). The extra time is joint settling before vacuum on/off (within 0.002 rad) and short conveyor waits.
