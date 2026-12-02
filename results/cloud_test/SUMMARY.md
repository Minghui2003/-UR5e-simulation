# Cloud test results (automated)

**How these were made:** the controller code in `webots/controllers/layup_matlab/` ran unchanged in
GNU Octave 8.4, and each Webots API call went through the test bridge in `tests/webots_bridge/` to a
**real Webots R2025a (Linux, headless)** running `webots/worlds/solar_cell_layup.wbt`. Physics,
motors, the UR5e model and the world are real Webots; only MATLAB was replaced by Octave. The
incoming cells use the same generator as MATLAB (`lcg_rand`, seed 1); a run on the group PC with
MATLAB gave identical numbers (checked with the earlier 12-cell version).

Station: 6 cells (2 x 3) fed out of the cell tester, default **medium speed** (2.5 rad/s, 0.20 m/s),
finished glass transferred into the stringer at the end. Screenshots are from the rendered E2_medium
run (no shadows: the container has software OpenGL only; a PC with a graphics card draws them).

| Experiment | Cells | Collisions | Mean cycle, cells 2-6 (s) | Cells/min | Last placement at (s) | Max position error (mm) | Max angle error (deg) | Twist range (deg) | Max FK vs measured pad, moving (mm) | Max joint diff Webots vs MATLAB at place (deg) |
|---|---|---|---|---|---|---|---|---|---|---|
| E1_baseline | 6 | 0 | 13.03 | 4.61 | 85.0 | 0.001 | 0.000 | -2.4..9.2 | 0.87 | 0.078 |
| E2_medium | 6 | 0 | 7.52 | 7.98 | 51.5 | 0.005 | 0.000 | -2.4..9.2 | 2.25 | 0.114 |
| E2_fast | 6 | 0 | 7.18 | 8.36 | 48.5 | 0.007 | 0.000 | -2.4..9.2 | 3.09 | 0.110 |
| E3_twist0 | 6 | 0 | 7.52 | 7.98 | 51.5 | 0.005 | 0.000 | -0.0..-0.0 | 2.25 | 0.114 |
| E3_twist20 | 6 | 0 | 7.52 | 7.98 | 51.4 | 0.005 | 0.000 | -4.9..18.4 | 2.25 | 0.114 |
| E3_twist30 | 6 | 0 | 7.51 | 7.99 | 51.4 | 0.008 | 0.000 | -7.3..27.6 | 2.25 | 0.114 |
| E4a_gap3 | 6 | 0 | 7.52 | 7.98 | 51.5 | 0.005 | 0.000 | -2.4..9.2 | 2.25 | 0.114 |
| E4b_glassX50 | 6 | 0 | 7.49 | 8.01 | 51.3 | 0.004 | 0.000 | -2.4..9.2 | 2.38 | 0.113 |

## What the numbers say

- **Medium speed meets the target:** 7.52 s per cell (target 8 s), 7.98 cells/min. The manual's slow
  baseline (E1) needs 13.0 s. E2_fast is only 0.3 s faster because the conveyor, not the robot,
  then limits the rate (the next cell is fed only after the robot lifts the previous one).
- **No collisions** in any run: self-collision of the arm is on and the controller checks the robot's
  contact points every 4 steps, start-up included.
- **Accuracy:** placement error at most about 0.01 mm and 0.0 deg; a real UR5e is quoted at +-0.03 mm
  repeatability plus calibration, vision and cell-handling errors, so say this in the report.
- **Closed loop:** measured joint angles at the place pose match MATLAB's plan within about 0.1 deg.
- **Twist (E3):** up to +-30 deg incoming twist is corrected with no change in time or accuracy.
- **Flexibility (E4):** a 3 mm gap or glass moved 50 mm only needs a change in `ur5e_params.m`.
- **FK vs measured pad while moving** reaches a few mm at medium/fast speed (arm dynamics within a
  16 ms step); at rest it is 0.003 mm.
