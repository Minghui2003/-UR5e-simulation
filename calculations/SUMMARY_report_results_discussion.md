# Report summary - Results and Discussion (draft text)

For the <= 10-page report. Gives the formulas, one worked example per method, and points to MATLAB/Webots for the
rest. About 2 pages. Full working for the team: `SUMMARY_team_step_by_step.md`. Copy, then edit into your own words.
Equation, table and figure numbers are placeholders: renumber to fit the report.

---

## Kinematic results

**Forward kinematics.** Each joint uses the standard D-H transform

  A_i = Rz(theta_i) Tz(d_i) Tx(a_i) Rx(alpha_i)                                                   (1)

and the pad pose follows from

  T_TCP = A1 A2 A3 A4 A5 A6 Tz(0.100)                                                             (2)

with the nominal UR5e parameters of Table X. At HOME, q = (0, -90, 90, -90, -90, 0) deg, Eq. (2) gives the pad at
(-0.4919, -0.1333, 0.3879) m with roll, pitch, yaw = (180, 0, 90) deg, i.e. pointing straight down. The same result
was obtained by hand and in MATLAB (`main_01_fk_verification`). With the link lengths rounded as in the Webots model,
the same D-H chain matches the simulated robot to 0.0004 mm (after a 180 deg base rotation).

**Inverse kinematics.** Because the pad always points down, the 6-DOF problem reduces to a base angle, a planar
two-link arm and a wrist that only sets the cell yaw psi. With the flange point f = (x, y, z + 0.100):

  q1 = atan2(fy, fx) + acos(d4 / r) + 90,   r = sqrt(fx^2 + fy^2)                                  (3)
  cos q3 = (X^2 + Z^2 - a2^2 - a3^2) / (2 a2 a3),   X = fx cos q1 + fy sin q1 + d5,   Z = fz + d6 - d1   (4)
  q2 = atan2(Z, X) - atan2(a3 sin q3, a2 + a3 cos q3)                                               (5)
  q4 = -90 - q2 - q3,   q5 = -90,   q6 = q1 - psi + 90                                              (6)

*Worked example (cell 1, target (0.357, 0.442, 0.002) m, psi = 90 deg):* r = 0.5682 m, q1 = -142.50 deg;
X = -0.4526 m, Z = 0.0391 m, cos q3 = -0.3841, q3 = 112.59 deg; q2 = -57.79 deg; q4 = -144.80 deg; q6 = -142.50 deg.
Substituting back into Eq. (2) returns the target. This solution is one of the eight analytical UR5e branches
(shoulder +1, elbow up, wrist -90), chosen so the arm never changes configuration.

The joint angles for the other five cells and for all 36 waypoints were computed in MATLAB (`main_02_ik_waypoints`)
with the same equations (Table Y); every solution reproduced its target to better than 1e-9 m. The elbow stayed between
85 and 134 deg and q5 = -90 deg throughout, so no singularity was approached. Eq. (6) also shows that an incoming cell
twist changes only q6: joint 6 alone corrects the cell orientation.

**Cycle-time prediction.** Every segment uses a quintic profile, whose peak speed is 1.875 times the mean, so

  T_joint = 1.875 max|dq| / v_joint,     T_linear = 1.875 |dz| / v_linear                           (7)

*Worked example (cell 2, E2_medium, 2.5 rad/s and 0.20 m/s):* pre-pick 1.3502 s + pick 0.9375 s + lift 1.4062 s +
pre-place 1.2819 s + place 0.9375 s + retract 0.9375 s + vacuum 2 x 0.3000 s = 7.45 s. The MATLAB model (`predict_layup`),
which also includes the conveyor, predicts a mean of 7.37 s over cells 2-6.

## Simulation results

Four experiments were run in Webots R2025a with the MATLAB controller (same random seed, so every run receives the
same six cells). Results were computed from the per-cell log with

  cycle(n) = t_place(n) - t_place(n-1),   throughput = 60 / mean cycle,   e_pos = sqrt(dx^2 + dy^2)   (8)

using cells 2-6 (cell 1 includes start-up). For E2_medium: (7.712 + 7.584 + 7.552 + 7.376 + 7.392) / 5 = 7.52 s,
60 / 7.52 = 7.98 cells/min. The other experiments were evaluated the same way (Table Z).

**Table Z. Simulation results (targets: cycle <= 8.0 s, position <= 0.5 mm, angle <= 0.5 deg).**

| Experiment | Speed (joint / linear) | Predicted cycle (s) | Measured cycle (s) | Cells/min | Max position error (mm) | Max angle error (deg) | Collisions |
|---|---|---|---|---|---|---|---|
| E1_baseline | 1.5 rad/s / 0.10 m/s | 12.94 | 13.03 | 4.61 | 0.001 | 0.000 | 0 |
| E2_medium | 2.5 rad/s / 0.20 m/s | 7.37 | 7.52 | 7.98 | 0.005 | 0.000 | 0 |
| E2_fast | 3.0 rad/s / 0.25 m/s | 7.00 | 7.18 | 8.36 | 0.007 | 0.000 | 0 |
| E3_twist30 | 2.5 / 0.20, twist up to +-30 deg | 7.37 | 7.51 | 7.99 | 0.008 | 0.000 | 0 |

Suggested figures: Webots station overview; glass with six placed cells (`04_glass_top_view.png`); bar chart of
measured vs predicted cycle time; one frame from the E3_twist30 video.

## Discussion

**Speed and throughput.** Raising the speed from E1 to E2_medium cut the cycle from 13.03 s to 7.52 s (-42 %) and
met the 8 s target. Increasing it further (E2_fast) saved only 0.34 s: the robot alone would need 6.2 s, but the
conveyor needs 5.0 s to bring the next cell after each pick, so the station becomes conveyor-limited. A faster feed
or a buffer of waiting cells, not a faster robot, is the next improvement.

**Precision.** Position errors stayed below 0.01 mm and orientation errors below 0.001 deg in every run, far inside
the 2 mm gap between cells. Accuracy hardly changed with speed (0.001 -> 0.007 mm) because the straight set-down
moves end at zero velocity. Measured joint angles matched the MATLAB plan within 0.114 deg.

**Flexibility.** In E3_twist30 cells arrived twisted by up to +27.6 deg and were placed with zero orientation error
at the same cycle time as E2_medium, confirming that joint 6 alone handles the correction (Eq. 6). Because the cell
targets are computed from the glass position and gap, a new layout needs only new parameters, not new tooling.

**Prediction vs simulation.** The model under-predicted the measured cycle by 0.7-2.5 %, because the controller waits
for every joint to settle within 0.002 rad before switching the vacuum, and conveyor timing varies slightly with each
cell. The agreement confirms the kinematic model and the trajectory timing.

**Limitations.** The simulated accuracy is better than a real line can achieve: the UR5e is specified at +-0.03 mm
repeatability, and a real cell would add vision, calibration and handling errors. The vacuum gripper was modelled as an
ideal attachment, cells as rigid 2 mm plates, and the station places single cells, whereas commercial layup machines
place whole strings, so their rates should be compared like with like.
