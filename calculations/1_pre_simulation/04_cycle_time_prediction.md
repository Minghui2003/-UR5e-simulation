# 4. Predicted cycle time (before simulation)

Quintic segments, peak speed factor 1.875:
- joint move: T = 1.875 x max|dq| (rad) / v_joint;  straight move: T = 1.875 x |dz| / v_linear;  minimum 0.25 s
- vacuum dwell 0.30 s on + 0.30 s off. Conveyor: (0.35 + 1.40) / 0.35 = 5.0 s from spawn to the photo-eye.

## Worked by hand: cell 2 at E2_medium (from cell 1 retract)
| Segment | Size | Time (s) |
|---|---|---|
| pre-pick (joint) | 103.2 deg = 1.800 rad | 1.875 x 1.800 / 2.5 = 1.35 |
| pick (down) | 0.10 m | 0.94 |
| vacuum on | | 0.30 |
| lift | 0.15 m | 1.41 |
| pre-place (joint) | 97.9 deg = 1.709 rad | 1.28 |
| place (down) | 0.10 m | 0.94 |
| vacuum off | | 0.30 |
| retract | 0.10 m | 0.94 |
| **Total** | | **7.45** |

## Model prediction per experiment (predict_layup / main_03, as-built table, twist 0)
| Experiment | Speeds | Predicted mean cycle, cells 2-6 (s) | Predicted last placement (s) |
|---|---|---|---|
| E1_baseline | 1.5 rad/s, 0.10 m/s | 12.94 | 82.5 |
| E2_medium | 2.5 rad/s, 0.20 m/s | 7.37 | 49.1 |
| E2_fast | 3.0 rad/s, 0.25 m/s | 7.00 | 46.0 |
| E3_twist30 | 2.5 rad/s, 0.20 m/s, twist +-30 deg | 7.37 | 49.1 |

E3_twist30 only changes the incoming twist (joint 6 does the correction), so its prediction equals E2_medium.
