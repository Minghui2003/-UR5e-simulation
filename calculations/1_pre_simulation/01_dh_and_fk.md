# 1. D-H table and forward kinematics (before simulation)

Standard D-H: A_i = Rz(theta_i) Tz(d_i) Tx(a_i) Rx(alpha_i). Tool: Tz(0.100) (suction-pad face). Units m, deg.
Hand work uses the **nominal** UR table; the Webots controller uses the **as-built** table (Webots rounds to 1 mm).

| Joint | d nominal (m) | a nominal (m) | alpha | d as-built | a as-built |
|---|---|---|---|---|---|
| 1 | 0.1625 | 0 | +90 | 0.163 | 0 |
| 2 | 0 | -0.425 | 0 | 0 | -0.425 |
| 3 | 0 | -0.3922 | 0 | 0 | -0.392 |
| 4 | 0.1333 | 0 | +90 | 0.134 | 0 |
| 5 | 0.0997 | 0 | -90 | 0.100 | 0 |
| 6 | 0.0996 | 0 | 0 | 0.100 | 0 |

## FK at HOME q = (0, -90, 90, -90, -90, 0) deg - running origin (nominal)

| After | Origin (x, y, z) m | Meaning |
|---|---|---|
| T01 | (0, 0, 0.1625) | rose by d1 |
| T02 | (0, 0, 0.5875) | upper arm points up |
| T03 | (-0.3922, 0, 0.5875) | forearm along -x |
| T04 | (-0.3922, -0.1333, 0.5875) | wrist offset d4 |
| T05 | (-0.4919, -0.1333, 0.5875) | d5 along -x |
| T06 | (-0.4919, -0.1333, 0.4879) | flange (d6 down) |
| T0_TCP | **(-0.4919, -0.1333, 0.3879)** | +0.100 tool, pad down |

Rotation of T0_TCP = [0 1 0; 1 0 0; 0 0 -1] -> roll 180, pitch 0, yaw 90 deg.

## Reference poses (nominal and as-built)

| q (deg) | D-H table | TCP x, y, z (m) | roll, pitch, yaw (deg) |
|---|---|---|---|
| (0,-90,90,-90,-90,0) | nominal | -0.4919, -0.1333, 0.3879 | 180.0, 0.0, 90.0 |
| (0,-90,90,-90,-90,0) | as-built | -0.4920, -0.1340, 0.3880 | 180.0, 0.0, 90.0 |
| (0,0,0,0,0,0) | nominal | -0.8172, -0.3329, 0.0628 | 90.0, 0.0, 0.0 |
| (0,0,0,0,0,0) | as-built | -0.8170, -0.3340, 0.0630 | 90.0, 0.0, 0.0 |
| (30,-60,80,-110,-90,45) | nominal | -0.5229, -0.4558, 0.1968 | 180.0, 0.0, 75.0 |
| (30,-60,80,-110,-90,45) | as-built | -0.5226, -0.4565, 0.1970 | 180.0, 0.0, 75.0 |

Check: your hand result must match to 4 decimals. Method: manual chapter 5.2-5.3.
