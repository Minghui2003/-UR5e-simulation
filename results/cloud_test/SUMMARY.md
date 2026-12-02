# Cloud test results (automated)

**How these were made:** in the cloud container that built the project, which has no MATLAB.
The controller code in `webots/controllers/layup_matlab/` ran unchanged in **GNU Octave 8.4**.
Each Webots API call went through the test bridge in `tests/webots_bridge/` to a **real Webots
R2025a (Linux, headless)** running `webots/worlds/solar_cell_layup.wbt`. Physics, motors,
the UR5e model and the world are real Webots; only MATLAB was replaced by Octave. The incoming
cells use the same generator (`lcg_rand`, seed 1) as MATLAB, so a MATLAB run on your laptop
gets the same twists. Rerun on your laptop for the numbers you report.

Each experiment folder holds that run's `results.txt` and `results.csv`. The screenshots are
from a rendered E1_baseline run (shadows off: the container has software OpenGL only; on a PC
with a graphics card Webots draws shadows). The world is the realistic version: factory hall
360 degree background, textured materials, factory props, all loaded from webots/assets.

| Experiment | Cells | Collisions | Mean cycle, cells 2-12 (s) | Cells/min | Last placement at (s) | Max position error (mm) | Max angle error (deg) | Twist range (deg) | Max FK vs measured pad, moving (mm) | Max joint diff Webots vs MATLAB at place (deg) |
|---|---|---|---|---|---|---|---|---|---|---|
| E1_baseline | 12 | 0 | 13.07 | 4.59 | 163.8 | 0.003 | 0.000 | -6.8..9.9 | 1.06 | 0.099 |
| E2_medium | 12 | 0 | 7.55 | 7.94 | 97.1 | 0.008 | 0.000 | -6.8..9.9 | 2.74 | 0.114 |
| E2_fast | 12 | 0 | 7.18 | 8.36 | 91.7 | 0.012 | 0.000 | -6.8..9.9 | 3.75 | 0.111 |
| E3_twist0 | 12 | 0 | 13.05 | 4.60 | 163.7 | 0.003 | 0.000 | -0.0..-0.0 | 1.06 | 0.099 |
| E3_twist20 | 12 | 0 | 13.08 | 4.59 | 163.9 | 0.003 | 0.000 | -13.7..19.8 | 1.06 | 0.099 |
| E3_twist30 | 12 | 0 | 13.09 | 4.58 | 163.9 | 0.003 | 0.000 | -20.5..29.8 | 1.06 | 0.099 |
| E4a_gap3 | 12 | 0 | 13.07 | 4.59 | 163.9 | 0.003 | 0.000 | -6.8..9.9 | 1.07 | 0.100 |
| E4b_glassX50 | 12 | 0 | 12.98 | 4.62 | 162.7 | 0.003 | 0.000 | -6.8..9.9 | 1.18 | 0.100 |

## What the numbers say

- **No collisions.** Self-collision of the arm is on and the controller checks contact points on
  the robot every 4 steps: 0 contacts in every experiment, including the start-up. (Testing
  found that the stretched start pose used to touch the tester machine and made the arm twitch;
  the machine was moved out of reach.)
- **Kinematics verified end to end.** Calibration at HOME: FK and the measured pad agree to
  0.003 mm with base yaw 0 (the robot node is turned 180 deg), and are about 1 m apart with
  the wrong yaw. At the place pose the measured joint angles match MATLAB's plan to within
  0.11 deg (target < 1 deg).
- **Prediction vs measurement (E1).** main_03 predicts 12.99 s between placements; Webots
  measured 13.07 s. The 0.08 s difference is the settling wait before vacuum on and off.
- **Speed (E2).** 1.5 rad/s and 0.10 m/s give 13.1 s per cell. 2.5 rad/s and 0.20 m/s give
  7.55 s, which meets the 8 s target. 3.0 rad/s and 0.25 m/s give only 7.18 s, although the robot
  itself needs about 6.0 s: the **conveyor becomes the bottleneck** (0.75 m at 0.15 m/s = 5 s of
  feeding, which starts only when the robot lifts the previous cell).
- **Accuracy.** The position error is 0.003 to 0.012 mm and grows with speed, because faster moves
  leave more tracking error to settle. That is far inside 0.5 mm, because a simulated motor holds
  position perfectly once settled. A real UR5e is quoted at +-0.03 mm repeatability, plus
  calibration, vision and cell-handling errors. Say this in the report.
- **FK vs measured pad while moving** reaches 1.1 mm (E1) to 3.8 mm (E2_fast). It comes from
  the arm's dynamics within a 16 ms step. At rest it is 0.003 mm.
- **Twist (E3).** Up to +-30 deg incoming twist is corrected, with no change in accuracy or
  cycle time (the wrist turns during the swing anyway).
- **Flexibility (E4).** A 3 mm gap or glass moved 50 mm needs only a change in
  `ur5e_params.m`. E4b needs the elbow at 44 deg for the farthest cell (still well away from the
  0 deg singularity).
