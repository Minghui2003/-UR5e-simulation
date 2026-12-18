# Summary - all experiments (post-simulation)

Laptop runs, 12 Dec 2026 (E2_medium: 3 Dec), repeated on 14 Dec 2026 with identical numbers. Same seed, so every run
sees the same cells. Targets: cycle <= 8.0 s, position <= 0.5 mm, angle <= 0.5 deg, 0 collisions.

| Experiment | Speeds | Predicted cycle (s) | Measured cycle, cells 2-6 (s) | Cells/min | 6 cells in (s) | Max pos err (mm) | Max angle err (deg) | Max joint diff (deg) | Twist range (deg) | Result |
|---|---|---|---|---|---|---|---|---|---|---|
| E1_baseline | 1.5 rad/s, 0.10 m/s | 12.94 | **13.03** | 4.61 | 85.0 | 0.0013 | 0.000 | 0.078 | -2.4..+9.2 | accurate, slower than 8 s (slow reference) |
| E2_medium | 2.5 rad/s, 0.20 m/s | 7.37 | **7.52** | 7.98 | 51.5 | 0.0046 | 0.000 | 0.114 | -2.4..+9.2 | PASS |
| E2_fast | 3.0 rad/s, 0.25 m/s | 7.00 | **7.18** | 8.36 | 48.5 | 0.0069 | 0.000 | 0.110 | -2.4..+9.2 | PASS |
| E3_twist30 | 2.5 rad/s, 0.20 m/s, twist +-30 deg | 7.37 | **7.51** | 7.99 | 51.4 | 0.0079 | 0.000 | 0.114 | -7.3..+27.6 | PASS |

## What the results show
- **Speed vs accuracy (E1 -> E2_medium -> E2_fast):** raising the speed cuts the cycle from 13.03 s to 7.52 s; going faster
  again only saves 0.34 s (7.18 s) because the conveyor then limits the rate. Accuracy stays far inside the targets
  (0.001 -> 0.007 mm).
- **Twist correction (E3_twist30):** cells arriving twisted up to +27.6 deg are placed with 0.000 deg error at the same
  cycle time as E2_medium. Only joint 6 changes.
- **Hand vs model vs simulation (E2_medium):** 7.45 s by hand, 7.37 s model, 7.52 s Webots.
- **Caveat:** simulated accuracy (< 0.01 mm) is far better than a real line (UR5e repeatability +-0.03 mm plus vision and
  cell-handling errors); the vacuum is modelled as an attach.

Per-experiment working: `<experiment>/analysis.md`. Video: `E3_twist30/E3_twist30_layup.mp4` (87 s, 1280x720).
