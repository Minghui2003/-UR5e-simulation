# Team summary - every calculation, step by step

For group members. Read top to bottom: each part uses the one before it. Every number here can be redone with a
calculator (set it to **degrees**). Keep **4 decimals** in intermediate values, wrap final angles to **-180 ... +180**,
and use **atan2(y, x)** (never tan^-1).

Source files: `1_pre_simulation/` (before Webots) and `2_post_simulation/` (after Webots, 4 experiments:
`E1_baseline`, `E2_medium`, `E2_fast`, `E3_twist30`). Theory: project manual v4.1, chapter 5 and Appendix C.
Every value below has been cross-checked in MATLAB R2026b.

Contents: 1 Station numbers - 2 D-H table - 3 Forward kinematics - 4 Inverse kinematics - 5 Safety checks -
6 Cycle time before the run - 7 Results after the run - 8 Predicted vs measured - 9 Words to know

---

## 1. Station numbers (where the cells go)

- Robot base = origin (0, 0, 0), z up. The suction pad always points straight down.
- Cell: length L = 0.1820 m, width W = 0.0910 m, modelled thickness 0.0020 m. Gap between cells: g = 0.0020 m.
- Module glass centre: (0.4500, 0.3500) m, top at z = 0.0000 m.
- Cells are turned 90 deg on the glass, so along x they sit **width** to width, along y **length** to length.

| Step | Formula | Working | Result |
|---|---|---|---|
| Pitch in x | W + g | 0.0910 + 0.0020 | 0.0930 m |
| Pitch in y | L + g | 0.1820 + 0.0020 | 0.1840 m |
| x of the 3 columns | x_glass - pitch_x, x_glass, x_glass + pitch_x | 0.4500 - 0.0930, 0.4500, 0.4500 + 0.0930 | 0.3570, 0.4500, 0.5430 m |
| y of the 2 rows | y_glass + pitch_y/2, y_glass - pitch_y/2 | 0.3500 + 0.0920, 0.3500 - 0.0920 | 0.4420, 0.2580 m |
| Pad height (TCP z) | glass top + half cell + pad offset | 0.0000 + 0.0010 + 0.0010 | 0.0020 m |

Cells 1-3 = row 1 (y = 0.4420 m), cells 4-6 = row 2 (y = 0.2580 m), yaw = 90 deg.
Pick point on the belt: (0.3500, -0.4500, 0.0020) m, yaw = incoming twist (nominal 0 deg).

---

## 2. D-H table (standard convention)

Each joint i is described by 4 numbers. Link matrix:

```
A_i = Rz(theta_i) . Tz(d_i) . Tx(a_i) . Rx(alpha_i)

      | cos t   -sin t cos al    sin t sin al    a cos t |
A_i = | sin t    cos t cos al   -cos t sin al    a sin t |
      | 0        sin al          cos al          d       |
      | 0        0               0               1       |
```

| Joint | d nominal (m) | a nominal (m) | alpha (deg) | d as-built (m) | a as-built (m) | What it is |
|---|---|---|---|---|---|---|
| 1 | 0.1625 | 0 | +90 | 0.163 | 0 | base (shoulder pan) |
| 2 | 0 | -0.4250 | 0 | 0 | -0.425 | shoulder lift |
| 3 | 0 | -0.3922 | 0 | 0 | -0.392 | elbow |
| 4 | 0.1333 | 0 | +90 | 0.134 | 0 | wrist 1 |
| 5 | 0.0997 | 0 | -90 | 0.100 | 0 | wrist 2 |
| 6 | 0.0996 | 0 | 0 | 0.100 | 0 | wrist 3 (flange) |

Tool (suction pad): Tz(0.1000 m) beyond the flange, along the flange z axis.
Hand work uses the **official (nominal)** UR5e numbers. Webots rounds them to 1 mm (**as-built**); the controller
uses as-built, which shifts FK by about 0.7 mm (HOME: 0.7141 mm; cell 3 place: 0.7538 mm) and IK angles by at most
0.1 deg (cell 3 max diff: 0.0614 deg at q3).

---

## 3. Forward kinematics (joint angles -> pad position)

Formula: `T_0_TCP = A1 . A2 . A3 . A4 . A5 . A6 . Tz(0.1000)`. Position `p` is column 4 of `T_0_TCP`.
ZYX roll-pitch-yaw from the top-left 3x3 rotation matrix `R`:
- `roll = atan2(r32, r33)`
- `pitch = atan2(-r31, sqrt(r11^2 + r21^2))`
- `yaw = atan2(r21, r11)`

### Worked 1: HOME, q = (0, -90, 90, -90, -90, 0) deg (nominal)

The six link matrices with these angles:

```
A1 = [1 0 0 0; 0 0 -1 0; 0 1 0 0.1625; 0 0 0 1]
A2 = [0 1 0 0; -1 0 0 0.4250; 0 0 1 0; 0 0 0 1]
A3 = [0 -1 0 0; 1 0 0 -0.3922; 0 0 1 0; 0 0 0 1]
A4 = [0 0 -1 0; -1 0 0 0; 0 1 0 0.1333; 0 0 0 1]
A5 = [0 0 1 0; -1 0 0 0; 0 -1 0 0.0997; 0 0 0 1]
A6 = [1 0 0 0; 0 1 0 0; 0 0 1 0.0996; 0 0 0 1]
```

Multiply one at a time and check the frame origin after each step (if one is wrong, that matrix has the error):

| After | Origin (x, y, z) m | What happened |
|---|---|---|
| A1 | (0.0000, 0.0000, 0.1625) | base height +d1 |
| A1 A2 | (0.0000, 0.0000, 0.5875) | upper arm points straight up (0.1625 + 0.4250) |
| ... A3 | (-0.3922, 0.0000, 0.5875) | forearm horizontal along -x |
| ... A4 | (-0.3922, -0.1333, 0.5875) | wrist offset d4 sideways (-y) |
| ... A5 | (-0.4919, -0.1333, 0.5875) | d5 along -x (-0.3922 - 0.0997) |
| ... A6 | (-0.4919, -0.1333, 0.4879) | flange, d6 downward (0.5875 - 0.0996) |
| ... Tz(0.1000) | **(-0.4919, -0.1333, 0.3879)** | pad face (0.4879 - 0.1000) |

Rotation part of `T_0_TCP = [0 1 0; 1 0 0; 0 0 -1]`:
`roll = atan2(0, -1) = 180.0 deg`, `pitch = atan2(0, sqrt(0^2 + 1^2)) = 0.0 deg`, `yaw = atan2(1, 0) = 90.0 deg`.
Third column `(0, 0, -1)` confirms the pad points straight down.

### Worked 2: Extra pose, q = (30, -60, 80, -110, -90, 45) deg (closed-form check, manual 5.2)

Angle sums: `theta23 = -60 + 80 = 20 deg`, `theta234 = -60 + 80 - 110 = -90 deg`, `theta5 = -90 deg`,
and `d6_tcp = d6 + 0.1000 = 0.1996 m`.
Trig values: `c1 = 0.8660, s1 = 0.5000, c2 = 0.5000, s2 = -0.8660, c23 = 0.9397, s23 = 0.3420, c234 = 0, s234 = -1, c5 = 0, s5 = -1`.

| Step | Formula | Working | Result |
|---|---|---|---|
| Arm-plane reach M | a2 c2 + a3 c23 + d5 s234 | (-0.4250)(0.5000) + (-0.3922)(0.9397) + (0.0997)(-1) = -0.2125 - 0.3685 - 0.0997 | -0.6807 m |
| px | M c1 + d4 s1 - d6_tcp (c1 c234 s5 - c5 s1) | (-0.6807)(0.8660) + (0.1333)(0.5000) - 0 = -0.5895 + 0.0666 | **-0.5229 m** |
| py | M s1 - d4 c1 - d6_tcp (s1 c234 s5 + c1 c5) | (-0.6807)(0.5000) - (0.1333)(0.8660) - 0 = -0.3404 - 0.1154 | **-0.4558 m** |
| pz | d1 + a2 s2 + a3 s23 - d5 c234 - d6_tcp s234 s5 | 0.1625 + 0.3681 - 0.1341 - 0 - 0.1996 | **0.1968 m** |
| RPY (pad down) | roll = 180, pitch = 0, yaw = q1 - q6 + 90 | yaw = 30 - 45 + 90 (also `atan2(0.9659, 0.2588)`) | **(180.0, 0.0, 75.0) deg** |

All 3 reference poses match Manual Appendix C.6 and `1_pre_simulation/01_dh_and_fk.md` to 4 decimals:
- `q = (0, 0, 0, 0, 0, 0)` -> nominal `(-0.8172, -0.3329, 0.0628)`, RPY `(90.0, 0.0, 0.0)` | as-built `(-0.8170, -0.3340, 0.0630)`
- `q = HOME` -> nominal `(-0.4919, -0.1333, 0.3879)`, RPY `(180.0, 0.0, 90.0)` | as-built `(-0.4920, -0.1340, 0.3880)`
- `q = (30, -60, 80, -110, -90, 45)` -> nominal `(-0.5229, -0.4558, 0.1968)`, RPY `(180.0, 0.0, 75.0)` | as-built `(-0.5226, -0.4565, 0.1970)`

---

## 4. Inverse kinematics (pad position -> joint angles)

Because the pad always points down, the arm splits into: base turns (`q1`), a 2-link arm (`q2, q3`), wrist keeps
the pad vertical (`q4, q5`), and wrist 3 turns the cell (`q6`).
Branch used everywhere: **shoulder +1, elbow up (`q3 > 0`), `q5 = -90 deg`**. Input: target `(x, y, z)` and yaw `psi`.

| Step | Formula |
|---|---|
| 1 | flange `f = (x, y, z + 0.1000)`; `r = sqrt(fx^2 + fy^2)` (must be > d4 = 0.1333 m) |
| 2 | `q1 = atan2(fy, fx) + acos(d4 / r) + 90` (wrap to -180 ... +180) |
| 3 | `X = fx cos q1 + fy sin q1 + d5` |
| 4 | `Z = fz + d6 - d1` |
| 5 | `cos q3 = (X^2 + Z^2 - a2^2 - a3^2) / (2 a2 a3)`; `q3 = +acos(...)` (out of reach if `abs(cos q3) > 1`) |
| 6 | `q2 = atan2(Z, X) - atan2(a3 sin q3, a2 + a3 cos q3)` (wrap to -180 ... +180) |
| 7 | `q4 = -90 - q2 - q3` |
| 8 | `q5 = -90` |
| 9 | `q6 = q1 - psi + 90` (wrap to -180 ... +180) |

Nominal constants: `a2^2 + a3^2 = 0.180625 + 0.153821 = 0.334446` (manual 5.4 prints `0.33444`; both give the same
`cos q3 = -0.3841` and `q3 = 112.59 deg` for cell 1), `2 a2 a3 = 0.333370`, `d6 - d1 = -0.0629`.
For every pick and place pose (`z = 0.0020 m`): `fz = 0.1020 m` and `Z = 0.1020 - 0.0629 = 0.0391 m`.

### Worked: cell 1 place, target (0.3570, 0.4420, 0.0020) m, psi = 90 deg

| Step | Working | Result |
|---|---|---|
| 1 | `f = (0.3570, 0.4420, 0.1020)`; `r = sqrt(0.3570^2 + 0.4420^2) = sqrt(0.127449 + 0.195364)` | r = 0.5682 m |
| 2 | `atan2(0.4420, 0.3570) = 51.0725`; `acos(0.1333 / 0.5682) = 76.4311`; `51.0725 + 76.4311 + 90` | q1 = 217.5036 = **-142.50 deg** |
| 3 | `cos q1 = -0.7933, sin q1 = -0.6088`; `0.3570(-0.7933) + 0.4420(-0.6088) + 0.0997` | X = **-0.4526 m** |
| 4 | `0.1020 + 0.0996 - 0.1625` | Z = **0.0391 m** |
| 5 | `X^2 + Z^2 = 0.20638`; `(0.20638 - 0.334446) / 0.333370 = -0.3841` | q3 = **112.59 deg** |
| 6 | `atan2(0.0391, -0.4526) = 175.0626`; `a3 sin q3 = -0.3621, a2 + a3 cos q3 = -0.2743 -> atan2 = -127.1481`; `175.0626 - (-127.1481) = 302.2107` | q2 = 302.2107 - 360 = **-57.79 deg** |
| 7 | `-90 - (-57.7893) - 112.5908` | q4 = **-144.80 deg** |
| 8 | fixed (pad down) | q5 = **-90.00 deg** |
| 9 | `217.5036 - 90 + 90 = 217.5036 -> wrap` | q6 = **-142.50 deg** |

**Answer:** `q = (-142.50, -57.79, 112.59, -144.80, -90.00, -142.50) deg` (rounded to 0.1 deg: `(-142.5, -57.8, 112.6, -144.8, -90.0, -142.5)`).
**FK back-check:** exact `q` returns `(0.3570, 0.4420, 0.0020) m` (error `1.85e-16 m`) and RPY `(180.0, 0.0, 90.0) deg`.
Using 2-decimal rounded angles gives FK error `0.0374 mm` (< 0.1 mm rule). *(Tip: keep at least 0.01 deg when
back-checking by hand; rounding to 0.1 deg first can add up to 0.9 mm of pure rounding drift on cells 3 and 4.)*

### Worked: pick, target (0.3500, -0.4500, 0.0020) m, and twist correction

- `r = sqrt(0.3500^2 + (-0.4500)^2) = 0.5701 m`
- `q1 = atan2(-0.4500, 0.3500) + acos(0.1333 / 0.5701) + 90 = -52.1250 + 76.4777 + 90 = 114.3527 -> 114.35 deg`
- `X = -0.4546 m`, `Z = 0.0391 m`, `cos q3 = (0.20818 - 0.334446) / 0.333370 = -0.3788 -> q3 = 112.26 deg`
- `q2 = 175.0840 - (-127.2923) - 360 = -57.62 deg`, `q4 = -90 - (-57.6237) - 112.2577 = -144.63 deg`, `q5 = -90.00 deg`
  *(Note: manual 5.6 writes `-144.64` from 2-decimal intermediates; full precision and Appendix E.3 give `-144.63`; both round to `-144.6` at 0.1 deg.)*
- `q6 = wrap(114.3527 - psi + 90)`:
  - `psi = 0 deg` (no twist): `204.3527 - 360 = -155.65 deg` (FK error `1.23e-16 m`, yaw `0.00 deg`)
  - `psi = +10 deg`: `194.3527 - 360 = -165.65 deg` (`-165.6` at 0.1 deg; FK yaw `+10.00 deg`)
  - `psi = -10 deg`: `214.3527 - 360 = -145.65 deg` (FK yaw `-10.00 deg`)
  - `psi = +27.55 deg` (`E3_twist30` cell 4): `176.8027 -> +176.80 deg` (FK yaw `+27.55 deg`)

**Only joint 6 changes with incoming twist.** That is why `E3_twist30` (up to +-30 deg) is just as fast and accurate as `E2_medium`.

### All 6 cells at the place pose — intermediate values & FK back-check (nominal, Z = 0.0391 m, q5 = -90 deg)

| Cell | Target (x, y) m | r (m) | q1 raw (deg) | X (m) | cos q3 | Hand q1 ... q6, nominal (0.01 deg) | FK err at 0.01 deg (mm) |
|---|---|---|---|---|---|---|---|
| 1 | 0.3570, 0.4420 | 0.5682 | 217.5036 | -0.4526 | -0.3841 | -142.50, -57.79, 112.59, -144.80, -90.00, -142.50 | 0.0374 |
| 2 | 0.4500, 0.4420 | 0.6308 | 212.2858 | -0.5168 | -0.1974 | -147.71, -52.21, 101.39, -139.17, -90.00, -147.71 | 0.0969 |
| 3 | 0.5430, 0.4420 | 0.7002 | 208.1701 | -0.5876 | +0.0372 | -151.83, -45.53, 87.87, -132.34, -90.00, -151.83 | 0.0350 |
| 4 | 0.3570, 0.2580 | 0.4405 | 198.2395 | -0.3201 | -0.6913 | -161.76, -68.46, 133.73, -155.27, -90.00, -161.76 | 0.0132 |
| 5 | 0.4500, 0.2580 | 0.5187 | 194.9360 | -0.4016 | -0.5149 | -165.06, -62.00, 120.99, -148.99, -90.00, -165.06 | 0.0409 |
| 6 | 0.5430, 0.2580 | 0.6012 | 192.6034 | -0.4865 | -0.2886 | -167.40, -54.89, 106.78, -141.89, -90.00, -167.40 | 0.0428 |

Exact-precision FK back-check error is <= `5.05e-16 m` on every cell; every row matches Manual Table 5.8 and Appendix E.3.

### Hand vs controller plan vs Webots measured (E2_medium)

| Cell | Hand calc, nominal (0.1 deg, Table 5.8) | Controller plan, as-built (deg) | Measured in Webots, E2_medium (deg) |
|---|---|---|---|
| 1 | -142.5, -57.8, 112.6, -144.8, -90, -142.5 | -142.57, -57.79, 112.65, -144.87, -90, -142.57 | -142.57, -57.88, 112.64, -144.77, -90, -142.57 |
| 2 | -147.7, -52.2, 101.4, -139.2, -90, -147.7 | -147.78, -52.22, 101.45, -139.23, -90, -147.78 | -147.78, -52.31, 101.43, -139.13, -90, -147.78 |
| 3 | -151.8, -45.5, 87.9, -132.3, -90, -151.8 | -151.89, -45.53, 87.93, -132.40, -90, -151.89 | -151.89, -45.63, 87.91, -132.28, -90, -151.89 |
| 4 | -161.8, -68.5, 133.7, -155.3, -90, -161.8 | -161.86, -68.45, 133.80, -155.35, -90, -161.86 | -161.86, -68.54, 133.79, -155.25, -90, -161.86 |
| 5 | -165.1, -62.0, 121.0, -149.0, -90, -165.1 | -165.14, -61.99, 121.05, -149.06, -90, -165.14 | -165.14, -62.09, 121.04, -148.95, -90, -165.14 |
| 6 | -167.4, -54.9, 106.8, -141.9, -90, -167.4 | -167.47, -54.89, 106.84, -141.95, -90, -167.47 | -167.47, -54.99, 106.82, -141.83, -90, -167.47 |

Hand vs controller: <= 0.1 deg (rounded link lengths). Controller vs measured: <= 0.1140 deg (motors sag slightly).
All 36 waypoints of all 6 cells: `1_pre_simulation/03_waypoints_nominal.csv` and `03_waypoints_asbuilt.csv`.

---

## 5. Safety checks (singularities and reach)

| Check | Rule | Our numbers | OK? |
|---|---|---|---|
| Wrist singularity | q5 must not be 0 | q5 = -90 deg always | yes |
| Elbow | q3 inside 30 ... 160 deg (not stretched or folded) | 84.80 ... 133.73 deg nominal (84.86 ... 133.80 as-built; 84.9 ... 133.8 in Manual E.5) | yes |
| Shoulder | flange outside cylinder r = d4 = 0.1333 m | nearest r = 0.4405 m (cell 4) | yes |
| Reach | r < 0.8500 m | farthest r = 0.7002 m (cell 3) | yes |

---

## 6. Cycle time BEFORE the run (prediction)

Every segment uses a quintic profile `s(tau) = 10 tau^3 - 15 tau^4 + 6 tau^5` (zero speed and acceleration at start
and end). Its peak speed is at `tau = 0.5`: `ds/dtau = 30(0.25)(0.25) = 1.8750`.
- **Joint move:** `T = max(0.25, 1.875 x max|dq| (rad) / v_joint)`
- **Straight move:** `T = max(0.25, 1.875 x |dz| (m) / v_linear)`
- **Vacuum dwells:** 0.3000 s on + 0.3000 s off.
- **Conveyor feed time:** `(0.3500 - (-1.4000)) / 0.3500 = 1.7500 / 0.3500 = 5.0000 s` after the robot signals `PICKED` (start of `lift`).

### Worked: cell 2 (starting at cell 1's retract pose, nominal waypoints)

Shortest-path unwrapped joint swings (biggest change is joint 1 in both moves):
- `pre-pick` (cell 1 retract `q1 = 217.5036 deg` -> pick `q1 = 114.3527 deg`): `|dq1| = 103.1509 deg = 1.8003 rad`.
- `pre-place` (pick `q1 = 114.3527 deg` -> cell 2 pre-place `q1 = 212.2858 deg`): `|dq1| = 97.9331 deg = 1.7093 rad`.

| Segment | Size | E1_baseline (1.5, 0.10) | E2_medium / E3_twist30 (2.5, 0.20) | E2_fast (3.0, 0.25) |
|---|---|---|---|---|
| pre-pick (joint) | 1.8003 rad (103.15 deg) | 1.875 x 1.8003 / 1.5 = 2.2504 | 1.875 x 1.8003 / 2.5 = 1.3502 | 1.875 x 1.8003 / 3.0 = 1.1252 |
| pick (down) | 0.1000 m | 1.875 x 0.1000 / 0.10 = 1.8750 | 1.875 x 0.1000 / 0.20 = 0.9375 | 1.875 x 0.1000 / 0.25 = 0.7500 |
| vacuum on | dwell | 0.3000 | 0.3000 | 0.3000 |
| lift (up) | 0.1500 m | 1.875 x 0.1500 / 0.10 = 2.8125 | 1.875 x 0.1500 / 0.20 = 1.4062 | 1.875 x 0.1500 / 0.25 = 1.1250 |
| pre-place (joint) | 1.7093 rad (97.93 deg) | 1.875 x 1.7093 / 1.5 = 2.1366 | 1.875 x 1.7093 / 2.5 = 1.2819 | 1.875 x 1.7093 / 3.0 = 1.0683 |
| place (down) | 0.1000 m | 1.8750 | 0.9375 | 0.7500 |
| vacuum off | dwell | 0.3000 | 0.3000 | 0.3000 |
| retract (up) | 0.1000 m | 1.8750 | 0.9375 | 0.7500 |
| **Hand robot total (cell 2)** | sum of 8 segments | **13.4245 s (13.42)** | **7.4509 s (7.45)** | **6.1685 s (6.17)** |
| Conveyor wait entering cell 2 | `max(0, 5.0 - T_after_PICKED)` | `max(0, 5.0 - 9.1129) = 0.0000` | `max(0, 5.0 - 4.9315) = 0.0685` | `max(0, 5.0 - 4.0502) = 0.9498` |
| **Hand total with wait (cell 2)** | robot + wait | **13.4245 s (13.42)** | **7.5194 s (7.52)** | **7.1183 s (7.12)** |
| MATLAB `predict_layup` (cell 2) | as-built model | 13.4246 s | 7.5195 s | 7.1184 s |
| Webots measured (cell 2) | `results.csv` | 13.504 s | 7.712 s (E3: 7.712 s) | 7.280 s |

At `E2_fast` the robot finishes cell 1's drop-off only `4.0502 s` after `PICKED`, so it waits `0.9498 s` for the
conveyor's `5.0000 s` feed. That is why going faster than `E2_medium` saves only about `0.35 s` per cell.
MATLAB model mean over cells 2-6 (`1_pre_simulation/04_cycle_time_prediction.md`): `E1_baseline` **12.94 s**,
`E2_medium` **7.37 s**, `E2_fast` **7.00 s**, `E3_twist30` **7.37 s** (cells 3-6 sit closer in `q1`, so the mean is
slightly shorter than cell 2; `E3_twist30` only changes `q6`, so its prediction equals `E2_medium`).

---

## 7. Results AFTER the run (post-calculation)

From each `2_post_simulation/<experiment>/results.csv` (and `results.txt` for calibration and collisions):

| Quantity | Formula |
|---|---|
| Cycle time of cell n | `t_place(n) - t_place(n-1)` |
| Mean cycle | `(cycle_2 + cycle_3 + cycle_4 + cycle_5 + cycle_6) / 5` (cell 1 includes start-up waiting) |
| Throughput | `60 / mean_cycle` (cells per minute) |
| Position error | `sqrt(dx^2 + dy^2)` |
| Joint tracking error | `max |q_meas - q_plan|` across all 6 cells and 6 joints |

### Worked: E2_medium

- Cycle cell 2 = `21.600 - 13.888 = 7.712 s`. Cells 2-6: `7.712, 7.584, 7.552, 7.376, 7.392 s`.
- Mean = `(7.712 + 7.584 + 7.552 + 7.376 + 7.392) / 5 = 37.616 / 5 = 7.5232 -> 7.52 s` (target <= 8.0 s: **PASS**).
- Throughput = `60 / 7.5232 = 7.9753 -> 7.98 cells/min` (target >= 7.5: **PASS**).
- Cell 1 position error = `sqrt((-0.0021)^2 + 0.0032^2) = 0.0038 mm`; worst cell = `0.0046 mm` (cell 6, target <= 0.5 mm: **PASS**).
- Max joint tracking error = `|-148.9477 - (-149.0617)| = 0.1140 deg` (cell 5, joint 4).

### All four experiments (verified from `results.csv`; full per-cell working in each `analysis.md`)

| Experiment | Cycles cells 2-6 (s) | Mean (s) | Cells/min | 6 cells in (s) | Max pos err (mm) | Max ang err (deg) | Max joint diff (deg) | Twist range (deg) | Collisions |
|---|---|---|---|---|---|---|---|---|---|
| E1_baseline | 13.504, 13.280, 13.056, 12.704, 12.592 | 13.03 | 4.61 | 85.0 | 0.0013 | 0.000 | 0.078 | -2.4 .. +9.2 | 0 |
| E2_medium | 7.712, 7.584, 7.552, 7.376, 7.392 | 7.52 | 7.98 | 51.5 | 0.0046 | 0.000 | 0.114 | -2.4 .. +9.2 | 0 |
| E2_fast | 7.280, 7.248, 7.200, 7.088, 7.072 | 7.18 | 8.36 | 48.5 | 0.0069 | 0.000* | 0.110 | -2.4 .. +9.2 | 0 |
| E3_twist30 | 7.712, 7.568, 7.536, 7.376, 7.376 | 7.51 | 7.99 | 51.4 | 0.0079 | 0.000 | 0.114 | -7.3 .. +27.6 | 0 |

*Minor rounding notes (checked against raw `results.csv`):*
- `E2_fast` `results.csv` logs `0.0002 deg` angle error on cells 2, 3, 5, 6 (`0.0001 deg` on cell 4), which rounds to
  `0.000 deg` at 3 decimals (still 2,500x below the `0.5 deg` target).
- Recomputing `sqrt(dx^2 + dy^2)` from the 4-decimal rounded `dx, dy` columns in `analysis.md` can differ by `0.0001 mm`
  from the unrounded `pos_err_mm` column in `results.csv` (e.g., `E2_medium` cell 6: `0.0045` vs `0.0046 mm`).

---

## 8. Predicted vs measured

| Experiment | Hand cell 2: robot / with wait (s) | MATLAB model mean 2-6 (s) | Webots mean 2-6 (s) | Difference (Webots - model) |
|---|---|---|---|---|
| E1_baseline | 13.42 / 13.42 | 12.94 | 13.03 | +0.09 s (+0.7 %) |
| E2_medium | 7.45 / 7.52 | 7.37 | 7.52 | +0.15 s (+2.0 % exact; +2.1 % from 7.37) |
| E2_fast | 6.17 / 7.12 | 7.00 | 7.18 | +0.18 s (+2.6 % exact; +2.5 % from 7.00) |
| E3_twist30 | 7.45 / 7.52 | 7.37 | 7.51 | +0.14 s (+1.9 %) |

Webots is `0.09-0.18 s` slower than the MATLAB model because before `vacuum on`/`off` the controller waits until every
joint settles within `0.002 rad` of its target, and conveyor arrival timing varies slightly with each cell's random
twist and lateral offset.

---

## 9. Words to know

- **D-H parameters:** 4 numbers per joint (`theta, d, a, alpha`) that describe the arm.
- **FK (Forward Kinematics):** joint angles -> pad position and orientation.
- **IK (Inverse Kinematics):** target pad pose -> joint angles.
- **TCP:** Tool Centre Point, here the suction-pad face (`0.1000 m` beyond the flange).
- **RPY:** roll, pitch, yaw (ZYX rotation convention).
- **Singularity:** a pose where the arm loses a direction of motion and joint speeds blow up.
- **Quintic profile:** 5th-order smooth motion curve that starts and stops at zero speed and acceleration.
- **Nominal vs as-built:** official UR5e datasheet lengths vs the 1 mm-rounded lengths inside the Webots PROTO model.
