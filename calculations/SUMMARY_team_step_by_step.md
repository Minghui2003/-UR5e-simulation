# Team summary - every calculation, step by step

For group members. Read top to bottom: each part uses the one before it. Every number here can be redone with a
calculator (set it to **degrees**). Source files: `1_pre_simulation/` (before Webots) and `2_post_simulation/`
(after Webots). Theory: manual v4.1, chapter 5 (`docs/Group1_SolarLayup_Project_Manual_v4.1.md`).

Contents: 1 Station numbers - 2 D-H table - 3 Forward kinematics - 4 Inverse kinematics - 5 Safety checks -
6 Cycle time before the run - 7 Results after the run - 8 Predicted vs measured - 9 Words to know

---

## 1. Station numbers (where the cells go)

- Robot base = origin (0, 0, 0), z up. The pad always points straight down.
- Cell: 182 x 91 mm, modelled 2 mm thick. Gap between cells: 2 mm.
- Cells are turned 90 deg on the glass, so along x they sit **width** to width, along y **length** to length.

| Step | Working | Result |
|---|---|---|
| Pitch in x | 0.091 + 0.002 | 0.093 m |
| Pitch in y | 0.182 + 0.002 | 0.184 m |
| x of the 3 columns | 0.450 - 0.093, 0.450, 0.450 + 0.093 | 0.357, 0.450, 0.543 m |
| y of the 2 rows | 0.350 + 0.184/2, 0.350 - 0.184/2 | 0.442, 0.258 m |
| Pad height (TCP z) | glass top 0 + half cell 0.001 + 0.001 | 0.002 m |

Cells 1-3 = row 1 (y = 0.442), cells 4-6 = row 2 (y = 0.258). Pick point on the belt: (0.350, -0.450, 0.002).

## 2. D-H table (standard convention)

Each joint i is described by 4 numbers. Link matrix:

```
A_i = Rz(theta_i) . Tz(d_i) . Tx(a_i) . Rx(alpha_i)

      | cos t   -sin t cos al    sin t sin al    a cos t |
A_i = | sin t    cos t cos al   -cos t sin al    a sin t |
      | 0        sin al          cos al          d       |
      | 0        0               0               1       |
```

| Joint | d (m) | a (m) | alpha | What it is |
|---|---|---|---|---|
| 1 | 0.1625 | 0 | +90 | base |
| 2 | 0 | -0.425 | 0 | shoulder |
| 3 | 0 | -0.3922 | 0 | elbow |
| 4 | 0.1333 | 0 | +90 | wrist 1 |
| 5 | 0.0997 | 0 | -90 | wrist 2 |
| 6 | 0.0996 | 0 | 0 | wrist 3 (flange) |

Tool (suction pad): 0.100 m beyond the flange, along the flange z axis.
These are the **official (nominal)** UR5e numbers. Webots rounds them to 1 mm (d1 0.163, a3 -0.392, d4 0.134,
d5 0.100, d6 0.100); the controller uses those, which changes joint angles by at most 0.1 deg.

## 3. Forward kinematics (joint angles -> pad position)

Formula: T = A1 . A2 . A3 . A4 . A5 . A6 . Tz(0.100). The position is column 4 of T.

### Worked: HOME, q = (0, -90, 90, -90, -90, 0) deg

The six matrices with these angles:

```
A1 = [1 0 0 0; 0 0 -1 0; 0 1 0 0.1625; 0 0 0 1]
A2 = [0 1 0 0; -1 0 0 0.425; 0 0 1 0; 0 0 0 1]
A3 = [0 -1 0 0; 1 0 0 -0.3922; 0 0 1 0; 0 0 0 1]
A4 = [0 0 -1 0; -1 0 0 0; 0 1 0 0.1333; 0 0 0 1]
A5 = [0 0 1 0; -1 0 0 0; 0 -1 0 0.0997; 0 0 0 1]
A6 = [1 0 0 0; 0 1 0 0; 0 0 1 0.0996; 0 0 0 1]
```

Multiply one at a time and check where the frame origin is after each step (if one is wrong, that matrix has the error):

| After | Origin (x, y, z) m | What happened |
|---|---|---|
| A1 | (0, 0, 0.1625) | base height d1 |
| A1 A2 | (0, 0, 0.5875) | upper arm points straight up (0.425) |
| ... A3 | (-0.3922, 0, 0.5875) | forearm horizontal along -x |
| ... A4 | (-0.3922, -0.1333, 0.5875) | wrist offset d4 sideways |
| ... A5 | (-0.4919, -0.1333, 0.5875) | d5 |
| ... A6 | (-0.4919, -0.1333, 0.4879) | flange, d6 downward |
| ... Tz(0.1) | **(-0.4919, -0.1333, 0.3879)** | pad face |

Rotation part of T = [0 1 0; 1 0 0; 0 0 -1]:
roll = atan2(r32, r33) = atan2(0, -1) = **180**, pitch = atan2(-r31, sqrt(r11^2 + r21^2)) = **0**,
yaw = atan2(r21, r11) = atan2(1, 0) = **90** deg. Third column (0, 0, -1) means the pad points straight down.

Check poses: q = 0 -> (-0.8172, -0.3329, 0.0628), RPY (90, 0, 0).
q = (30, -60, 80, -110, -90, 45) -> (-0.5229, -0.4558, 0.1968), RPY (180, 0, 75).

## 4. Inverse kinematics (pad position -> joint angles)

Because the pad always points down, the arm splits into: base turns (q1), a 2-link arm (q2, q3), wrist keeps the pad
vertical (q4, q5) and turns the cell (q6). Input: target (x, y, z) and cell yaw psi.

| Step | Formula |
|---|---|
| 1 | flange f = (x, y, z + 0.100);  r = sqrt(fx^2 + fy^2) |
| 2 | q1 = atan2(fy, fx) + acos(d4 / r) + 90 |
| 3 | X = fx cos q1 + fy sin q1 + d5 |
| 4 | Z = fz + d6 - d1 |
| 5 | cos q3 = (X^2 + Z^2 - a2^2 - a3^2) / (2 a2 a3);  q3 = +acos(...) |
| 6 | q2 = atan2(Z, X) - atan2(a3 sin q3, a2 + a3 cos q3) |
| 7 | q4 = -90 - q2 - q3 |
| 8 | q5 = -90 |
| 9 | q6 = q1 - psi + 90 |

Handy constants: a2^2 + a3^2 = 0.33444, 2 a2 a3 = 0.33337, d6 - d1 = -0.0629.
Rules: use atan2 (not tan^-1), keep 4 decimals, wrap every final angle into -180 ... +180.

### Worked: cell 1 place, target (0.357, 0.442, 0.002), psi = 90

| Step | Working | Result |
|---|---|---|
| 1 | f = (0.357, 0.442, 0.102); r = sqrt(0.127449 + 0.195364) | r = 0.5682 m |
| 2 | atan2(0.442, 0.357) = 51.072; acos(0.1333 / 0.5682) = 76.431; 51.072 + 76.431 + 90 | q1 = 217.50 = **-142.50** |
| 3 | cos q1 = -0.7933, sin q1 = -0.6088; 0.357(-0.7933) + 0.442(-0.6088) + 0.0997 | X = **-0.4526** |
| 4 | 0.102 + 0.0996 - 0.1625 | Z = **0.0391** |
| 5 | X^2 + Z^2 = 0.20638; (0.20638 - 0.33444) / 0.33337 = -0.3841 | q3 = **112.59** |
| 6 | atan2(0.0391, -0.4526) = 175.063; a3 sin q3 = -0.3621, a2 + a3 cos q3 = -0.2743 -> atan2 = -127.148; 175.063 + 127.148 = 302.21 | q2 = 302.21 - 360 = **-57.79** |
| 7 | -90 + 57.79 - 112.59 | q4 = **-144.80** |
| 8 | fixed | q5 = **-90** |
| 9 | 217.50 - 90 + 90 = 217.50 | q6 = **-142.50** |

**q = (-142.5, -57.8, 112.6, -144.8, -90.0, -142.5) deg.** Put it back into section 3: you get (0.357, 0.442, 0.002).

### Worked: pick, target (0.350, -0.450, 0.002), psi = 0

r = 0.5701; q1 = -52.125 + 76.478 + 90 = **114.35**; X = -0.4546, Z = 0.0391; cos q3 = -0.3788 -> q3 = **112.26**;
q2 = 175.084 + 127.293 - 360 = **-57.62**; q4 = **-144.64**; q5 = -90; q6 = 114.35 - 0 + 90 = 204.35 -> **-155.65**.

**Twist:** if the cell arrives twisted by +10 deg (psi = 10), only q6 changes: 114.35 - 10 + 90 = 194.35 -> -165.65.
So joint 6 alone corrects any twist. That is why E3_twist30 (up to +-30 deg) is just as fast and accurate.

### All 6 cells at the place pose

| Cell | Target (x, y) | Hand calc, nominal (deg) | Controller plan, Webots lengths (deg) | Measured in Webots, E2_medium (deg) |
|---|---|---|---|---|
| 1 | 0.357, 0.442 | -142.5, -57.8, 112.6, -144.8, -90, -142.5 | -142.57, -57.79, 112.65, -144.87, -90, -142.57 | -142.57, -57.88, 112.64, -144.77, -90, -142.57 |
| 2 | 0.450, 0.442 | -147.7, -52.2, 101.4, -139.2, -90, -147.7 | -147.78, -52.22, 101.45, -139.23, -90, -147.78 | -147.78, -52.31, 101.43, -139.13, -90, -147.78 |
| 3 | 0.543, 0.442 | -151.8, -45.5, 87.9, -132.3, -90, -151.8 | -151.89, -45.53, 87.93, -132.40, -90, -151.89 | -151.89, -45.63, 87.91, -132.28, -90, -151.89 |
| 4 | 0.357, 0.258 | -161.8, -68.5, 133.7, -155.3, -90, -161.8 | -161.86, -68.45, 133.80, -155.35, -90, -161.86 | -161.86, -68.54, 133.79, -155.25, -90, -161.86 |
| 5 | 0.450, 0.258 | -165.1, -62.0, 121.0, -149.0, -90, -165.1 | -165.14, -61.99, 121.05, -149.06, -90, -165.14 | -165.14, -62.09, 121.04, -148.95, -90, -165.14 |
| 6 | 0.543, 0.258 | -167.4, -54.9, 106.8, -141.9, -90, -167.4 | -167.47, -54.89, 106.84, -141.95, -90, -167.47 | -167.47, -54.99, 106.82, -141.83, -90, -167.47 |

Hand vs controller: <= 0.1 deg (rounded link lengths). Controller vs measured: <= 0.114 deg (motors sag slightly).
Every waypoint of every cell: `1_pre_simulation/03_waypoints_nominal.csv`.

## 5. Safety checks (singularities and reach)

| Check | Rule | Our numbers | OK? |
|---|---|---|---|
| Wrist singularity | q5 must not be 0 | q5 = -90 always | yes |
| Elbow | q3 not near 0 (stretched) or > 160 (folded) | 84.9 ... 133.8 deg over all waypoints | yes |
| Shoulder | flange outside r = d4 = 0.133 m | nearest r = 0.44 m | yes |
| Reach | r < 0.85 m | farthest r = 0.70 m (cell 3) | yes |

## 6. Cycle time BEFORE the run (prediction)

Each move uses a smooth (quintic) profile; its peak speed is 1.875 x the average, so:
**joint move T = 1.875 x biggest joint change (rad) / v_joint**, **straight move T = 1.875 x distance (m) / v_linear**,
plus 0.30 s vacuum on and 0.30 s vacuum off.

### Worked: cell 2 (start at cell 1's retract pose)

| Segment | Size | E1_baseline 1.5 rad/s, 0.10 m/s | E2_medium 2.5 rad/s, 0.20 m/s | E2_fast 3.0 rad/s, 0.25 m/s |
|---|---|---|---|---|
| pre-pick (joint) | 103.2 deg = 1.800 rad | 1.875 x 1.800 / 1.5 = 2.25 | 1.875 x 1.800 / 2.5 = 1.35 | 1.13 |
| pick (down) | 0.10 m | 1.875 x 0.10 / 0.10 = 1.88 | 0.94 | 0.75 |
| vacuum on | | 0.30 | 0.30 | 0.30 |
| lift | 0.15 m | 2.81 | 1.41 | 1.12 |
| pre-place (joint) | 97.9 deg = 1.709 rad | 2.14 | 1.28 | 1.07 |
| place (down) | 0.10 m | 1.88 | 0.94 | 0.75 |
| vacuum off | | 0.30 | 0.30 | 0.30 |
| retract | 0.10 m | 1.88 | 0.94 | 0.75 |
| **Robot total** | | **13.43 s** | **7.46 s** | **6.17 s** |
| Measured cell 2 | | 13.50 s | 7.71 s | 7.28 s |

At E2_fast the robot would be ready after 6.2 s but has to wait for the next cell: the conveyor needs 5.0 s
((0.35 + 1.40) / 0.35) to bring it after the robot says PICKED. The MATLAB model that includes the conveyor
predicts 7.0 s. That is why going faster than E2_medium hardly helps.

MATLAB model mean over cells 2-6 (`1_pre_simulation/04_cycle_time_prediction.md`): E1 12.94 s, E2_medium 7.37 s,
E2_fast 7.00 s, E3_twist30 7.37 s. (Cells further away take longer, so the mean differs from cell 2.)

## 7. Results AFTER the run (post-calculation)

From each `2_post_simulation/<experiment>/results.csv`:

| Quantity | Formula |
|---|---|
| Cycle time of cell n | t_place(n) - t_place(n-1) |
| Mean cycle | average of cells 2-6 (cell 1 includes start-up waiting) |
| Throughput | 60 / mean cycle (cells per minute) |
| Position error | sqrt(dx^2 + dy^2) |

### Worked: E2_medium

Cycle cell 2 = 21.600 - 13.888 = 7.712 s. Cells 2-6: 7.712, 7.584, 7.552, 7.376, 7.392.
Mean = 37.616 / 5 = **7.52 s** (target <= 8 s: PASS). Throughput = 60 / 7.523 = **7.98 cells/min**.
Cell 1 position error = sqrt(0.0021^2 + 0.0032^2) = 0.0038 mm; worst cell 0.0046 mm (target <= 0.5 mm: PASS).

### All four experiments (same method; working in each `analysis.md`)

| Experiment | Cycles cells 2-6 (s) | Mean (s) | Cells/min | Max position error (mm) | Max angle error (deg) | Collisions |
|---|---|---|---|---|---|---|
| E1_baseline | 13.504, 13.280, 13.056, 12.704, 12.592 | 13.03 | 4.61 | 0.0013 | 0.000 | 0 |
| E2_medium | 7.712, 7.584, 7.552, 7.376, 7.392 | 7.52 | 7.98 | 0.0046 | 0.000 | 0 |
| E2_fast | 7.280, 7.248, 7.200, 7.088, 7.072 | 7.18 | 8.36 | 0.0069 | 0.000 | 0 |
| E3_twist30 | 7.712, 7.568, 7.536, 7.376, 7.376 | 7.51 | 7.99 | 0.0079 | 0.000 | 0 |

## 8. Predicted vs measured

| Experiment | Hand, cell 2 (s) | MATLAB model mean (s) | Webots mean (s) | Difference model vs Webots |
|---|---|---|---|---|
| E1_baseline | 13.43 | 12.94 | 13.03 | +0.7 % |
| E2_medium | 7.46 | 7.37 | 7.52 | +2.1 % |
| E2_fast | 6.17 (robot only) | 7.00 | 7.18 | +2.5 % |
| E3_twist30 | 7.46 | 7.37 | 7.51 | +1.9 % |

Webots is slightly slower because before vacuum on/off the controller waits until every joint is within 0.002 rad
of its target, and the conveyor timing varies a little with each cell's twist and offset.

## 9. Words to know

- **D-H parameters:** 4 numbers per joint that describe the arm.  **FK:** angles -> position.  **IK:** position -> angles.
- **TCP:** tool centre point, here the pad face.  **RPY:** roll, pitch, yaw.  **Singularity:** a pose where the arm loses
  a direction of motion.  **Quintic profile:** smooth move that starts and stops at zero speed.
- **Nominal vs as-built:** official UR numbers vs the rounded numbers in the Webots model.
