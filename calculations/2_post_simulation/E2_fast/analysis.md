# E2_fast - post-simulation calculation

Run on the group laptop (MATLAB R2026a + Webots R2025a, 12 Dec 2026, seed 1). Speeds: 3.0 rad/s, 0.25 m/s.
Raw data: `results.csv`, `results.txt`, screenshots.

## Per cell (from results.csv)
| Cell | Twist (deg) | Lateral (mm) | t_place (s) | Cycle (s) | Wait (s) | dx (mm) | dy (mm) | Position error sqrt(dx^2+dy^2) (mm) | Angle error (deg) |
|---|---|---|---|---|---|---|---|---|---|
| 1 | -2.4 | +4.4 | 12.608 | 11.040 | 4.96 | -0.0026 | +0.0042 | 0.0049 | 0.000 |
| 2 | +1.8 | -3.4 | 19.888 | 7.280 | 0.77 | +0.0003 | +0.0037 | 0.0037 | 0.000 |
| 3 | +1.6 | +5.0 | 27.136 | 7.248 | 0.85 | -0.0021 | -0.0006 | 0.0022 | 0.000 |
| 4 | +9.2 | -0.0 | 34.336 | 7.200 | 0.83 | -0.0001 | +0.0004 | 0.0004 | 0.000 |
| 5 | +4.8 | -0.9 | 41.424 | 7.088 | 0.93 | +0.0003 | -0.0040 | 0.0040 | 0.000 |
| 6 | +2.0 | -2.3 | 48.496 | 7.072 | 0.99 | +0.0008 | -0.0069 | 0.0069 | 0.000 |

Cell 1 includes the start-up wait, so the mean uses cells 2-6. Cycle(n) = t_place(n) - t_place(n-1),
e.g. cell 2: 19.888 - 12.608 = 7.280 s.

## Results
| Quantity | Working | Value | Target | Pass? |
|---|---|---|---|---|
| Mean cycle (cells 2-6) | (7.280 + 7.248 + 7.200 + 7.088 + 7.072) / 5 | **7.18 s** | <= 8.0 s | PASS |
| Throughput | 60 / 7.178 | **8.36 cells/min** | >= 7.5 | PASS |
| 6-cell layup | t_place(6) | 48.5 s | | |
| Max position error | max over cells | **0.0069 mm** | <= 0.5 mm | PASS |
| Max angle error | max over cells | **0.000 deg** | <= 0.5 deg | PASS |
| Incoming twist range | min .. max | -2.4 .. +9.2 deg | corrected | PASS |
| Joint tracking at place | max abs(q_meas - q_plan) | 0.110 deg | | |
| Calibration at HOME | from results.txt | pad error with D-H base yaw 0 = 0.003 mm, yaw 180 = 1019.913 mm -> using 0 deg (PASS, limit 2 mm) | < 2 mm | PASS |
| Collisions | from results.txt | 0 sample(s) with contact (0 of them at start-up, before HOME) -> PASS | 0 | PASS |

## Predicted vs measured
Predicted (`1_pre_simulation/04_cycle_time_prediction.md`): 7.00 s. Measured: 7.18 s. Difference: +0.18 s
(+2.5 %). The extra time is joint settling before vacuum on/off (within 0.002 rad) and short conveyor waits.
