<p align="center"><img src="docs/media/banner.jpg" alt="Solar cell layup by a 6-axis cobot: UR5e with its six joints labelled" width="100%"></p>

A solar module starts as a sheet of glass with cells laid on it in a grid. This project simulates that station of a PV
module line. A **UR5e** cobot picks half-cut cells off a conveyor, turns each one 90°, and lays a 2 × 3 module with 2 mm
gaps. The robot moves with forward and inverse kinematics that we derived and coded in **MATLAB**; no built-in solver
is used. The station runs in **Webots R2025a**.

<p align="center"><img src="docs/media/results.jpg" alt="6 of 6 cells laid, 7.52 s per cell, 0.005 mm placement error, 0.11 degrees Webots vs MATLAB, 0 collisions" width="100%"></p>

## Video

<p align="center"><a href="docs/media/film.mp4"><img src="docs/media/film_preview.webp" alt="The full layup, ten camera angles, with captions" width="100%"></a></p>
<p align="center"><sub>One complete run, ten camera angles, about 3× speed. Click for the HD film (<code>docs/media/film.mp4</code>, 24 s, 1280 × 720).</sub></p>

<table>
  <tr>
    <td width="33%"><img src="docs/media/loop_pick.webp" alt="Robot picking a cell"><br><b>Pick</b><br><sub>The pad lands 1 mm above the cell, vacuum on for 0.3 s.</sub></td>
    <td width="33%"><img src="docs/media/loop_place.webp" alt="Robot placing a cell"><br><b>Place</b><br><sub>The last 100 mm run straight down, slowing to zero at contact.</sub></td>
    <td width="33%"><img src="docs/media/loop_top.webp" alt="The module filling up, seen from above"><br><b>From above</b><br><sub>The 2 × 3 grid fills up, one cell every 7.5 s.</sub></td>
  </tr>
</table>

## Process

<table>
  <tr>
    <td width="33%"><img src="docs/media/step1_feed.jpg" alt="Cell leaves the tester"><br><b>Feed</b><br><sub>A tested cell leaves the tester and rides the belt at 0.35 m/s.</sub></td>
    <td width="33%"><img src="docs/media/step2_detect.jpg" alt="Photo-eye"><br><b>Detect</b><br><sub>Its front edge breaks the photo-eye beam: the belt stops, the PLC signals READY.</sub></td>
    <td width="33%"><img src="docs/media/step3_pick.jpg" alt="Pick"><br><b>Pick</b><br><sub>Down 100 mm, vacuum on, up 150 mm. PICKED tells the PLC to feed the next cell.</sub></td>
  </tr>
  <tr>
    <td><img src="docs/media/step4_turn.jpg" alt="Turn"><br><b>Turn</b><br><sub>One joint move to above the target. Wrist 3 turns the cell 90° minus its twist.</sub></td>
    <td><img src="docs/media/step5_place.jpg" alt="Place"><br><b>Place</b><br><sub>Straight down, vacuum off, straight up. Steps 2 to 5 repeat six times.</sub></td>
    <td><img src="docs/media/step6_transfer.jpg" alt="Transfer"><br><b>Transfer</b><br><sub>The finished glass rolls over the outfeed into the stringer.</sub></td>
  </tr>
</table>

## System

<p align="center"><img src="docs/media/system.jpg" alt="The station table feeds the kinematics and the motion plan, whose joint angles drive both the MATLAB prediction and the Webots station" width="100%"></p>

The prediction and the Webots controller call the same MATLAB functions (`plan_cycle.m`), so the maths below is the
maths that moves the robot.

| Item | Value |
|---|---|
| Robot | Universal Robots UR5e, 6 axes, 850 mm reach, 5 kg payload |
| Cell | Half-cut, 182 × 91 × 2 mm |
| Module | 2 × 3 cells with 2 mm gaps, on 400 × 440 mm glass, every cell turned 90° |
| Gripper | Single vacuum pad on the tool flange, 100 mm long |
| Feed | Cell tester → belt at 0.35 m/s → photo-eye stop at the pick point (0.350, −0.450) m |
| Safety | No fence: two safety laser scanners, hazard-taped zone, E-stops, stack light |

## Kinematics

### D-H parameters

<table>
  <tr>
    <td width="46%"><img src="docs/media/chart_tcp_path.png" alt="Path of the pad over the station, top view"></td>
    <td>

| i | d (m) | a (m) | α | θ |
|:-:|--:|--:|--:|:--|
| 1 | 0.1625 | 0 | 90° | q₁ |
| 2 | 0 | −0.425 | 0 | q₂ |
| 3 | 0 | −0.3922 | 0 | q₃ |
| 4 | 0.1333 | 0 | 90° | q₄ |
| 5 | 0.0997 | 0 | −90° | q₅ |
| 6 | 0.0996 | 0 | 0 | q₆ |

Standard convention, the official UR5e table. The suction pad is 0.100 m beyond frame 6.
Webots rounds the lengths to 1 mm (d₁ 0.163, d₄ 0.134, d₅ = d₆ 0.100, a₃ −0.392); the controller uses those
**as-built** values, like a robot's factory calibration.

</td>
  </tr>
</table>

### Forward kinematics

```math
T_0^{\,pad} = \left(\prod_{i=1}^{6} A_i\right) T_z(0.100),\qquad
A_i = \begin{bmatrix}
c_{\theta_i} & -s_{\theta_i}c_{\alpha_i} & s_{\theta_i}s_{\alpha_i} & a_i c_{\theta_i}\\
s_{\theta_i} & c_{\theta_i}c_{\alpha_i} & -c_{\theta_i}s_{\alpha_i} & a_i s_{\theta_i}\\
0 & s_{\alpha_i} & c_{\alpha_i} & d_i\\
0 & 0 & 0 & 1
\end{bmatrix}
```

At HOME, q = (0, −90, 90, −90, −90, 0)°, the pad is at **(−0.4919, −0.1333, 0.3879) m**, pointing straight down.

### Inverse kinematics

The pad always points straight down, so the wrist is fixed at q₅ = −90° and the arm solves in a vertical plane.
We use one branch: shoulder +1, elbow up.

| Step | Solve | Equation |
|:-:|---|---|
| 1 | Flange point | $f = (x,\ y,\ z + 0.100)$, $\ r = \sqrt{f_x^2 + f_y^2}$ |
| 2 | Base | $q_1 = \mathrm{atan2}(f_y, f_x) + \arccos(d_4 / r) + 90^\circ$ |
| 3 | Plane coordinates | $X = f_x\cos q_1 + f_y\sin q_1 + d_5,\quad Z = f_z + d_6 - d_1$ |
| 4 | Elbow | $\cos q_3 = \dfrac{X^2 + Z^2 - a_2^2 - a_3^2}{2 a_2 a_3}$ |
| 5 | Shoulder | $q_2 = \mathrm{atan2}(Z, X) - \mathrm{atan2}(a_3\sin q_3,\ a_2 + a_3\cos q_3)$ |
| 6 | Wrist | $q_4 = -90^\circ - q_2 - q_3,\quad q_5 = -90^\circ,\quad q_6 = q_1 - \psi + 90^\circ$ |

ψ is the cell's yaw on the glass. The general solver (`ur5e_ik.m`) finds all eight solutions; every pad-down answer
matches one of them. With q₅ fixed at −90° the wrist singularity (q₅ = 0) cannot happen.

<details>
<summary><b>Worked example: cell 1 onto the glass</b></summary>

<br>

| Quantity | Value |
|---|---|
| Target pad position | (0.357, 0.442, 0.002) m, yaw ψ = 90° |
| Flange point, r | (0.357, 0.442, 0.102) m, r = 0.5682 m |
| q₁ | 51.072 + 76.431 + 90 = 217.50° → **−142.50°** |
| X, Z | −0.4526 m, 0.0391 m |
| cos q₃ | (0.20638 − 0.33444) / 0.33337 = −0.3841 → q₃ = **112.59°** |
| q₂ | 175.063 − (−127.148) = 302.21° → **−57.79°** |
| q₄, q₅, q₆ | **−144.80°, −90.00°, −142.50°** |
| FK of those angles | (0.357, 0.442, 0.002) m, RPY (180, 0, 90)° |

The controller's as-built table gives (−142.57, −57.79, 112.65, −144.87, −90.00, −142.57)°: under 0.1° apart.
All six cells: `calculations/1_pre_simulation/02_ik_cell_targets.md`.

</details>

## Results

Default experiment `E2_medium` (joints 2.5 rad/s, straight moves 0.20 m/s), one run in Webots:

| Cell | Predicted cycle (s) | Simulated cycle (s) | Waited for the belt (s) | Position error (mm) |
|:-:|--:|--:|--:|--:|
| 1 | 12.27 | 12.16 * | 4.96 | 0.004 |
| 2 | 7.52 | 7.71 | 0.00 | 0.004 |
| 3 | 7.47 | 7.58 | 0.02 | 0.002 |
| 4 | 7.34 | 7.55 | 0.03 | 0.001 |
| 5 | 7.29 | 7.38 | 0.13 | 0.003 |
| 6 | 7.26 | 7.39 | 0.22 | 0.005 |

\* Cell 1 includes the move from HOME and the first cell's ride out of the tester.

| Throughput | Value |
|---|---|
| Six cells, start to last place | 53.4 s |
| Mean cycle, cells 2 to 6 | 7.52 s, 7.98 cells/min (takt 8.0 s) |
| Simulated against predicted | 0.15 s slower: the settling wait before each vacuum switch |

<p align="center"><img src="docs/media/chart_cycle_timeline.png" alt="One cycle: eight motions" width="100%"></p>

<table>
  <tr>
    <td width="50%"><img src="docs/media/chart_joints.png" alt="Joint angles over time"><br><sub>Joint angles measured in Webots. q₅ never leaves −90°.</sub></td>
    <td width="50%"><img src="docs/media/chart_closed_loop.png" alt="Measured minus planned joint angles"><br><sub>Webots against the MATLAB plan at each place pose.</sub></td>
  </tr>
  <tr>
    <td><img src="docs/media/chart_cycle_time.png" alt="Cycle time per experiment"><br><sub>Eight experiments: only the slow baseline misses the takt.</sub></td>
    <td><img src="docs/media/chart_accuracy.png" alt="Placement error per experiment"><br><sub>Worst placement error per experiment, log scale.</sub></td>
  </tr>
</table>

| Experiment | Speeds | Predicted (s) | Simulated (s) | Max error (mm) | Collisions |
|---|---|--:|--:|--:|:-:|
| E1_baseline | 1.5 rad/s, 0.10 m/s | 12.94 | 13.03 | 0.001 | 0 |
| **E2_medium** | 2.5 rad/s, 0.20 m/s | 7.37 | **7.52** | 0.005 | 0 |
| E2_fast | 3.0 rad/s, 0.25 m/s | 7.00 | 7.18 | 0.007 | 0 |
| E3_twist30 | medium, twist up to ±30° | 7.37 | 7.51 | 0.008 | 0 |

E2_fast is only 0.3 s quicker: at that speed the conveyor sets the pace, because the next cell is fed only after
the robot lifts the previous one.

### How we checked the maths

| Check | Largest error | Result |
|---|--:|:-:|
| HOME pose against the manual's hand calculation | 2.0 × 10⁻⁵ | Pass |
| D-H model (as-built, base yaw 180°) against the Webots UR5e PROTO, 500 poses | 0.0004 mm | Pass |
| General IK then FK, 1000 random poses (7.1 solutions per pose) | 5.0 × 10⁻¹⁴ m | Pass |
| Pad-down IK then FK, 336 layup poses, each equal to a general solution | 1.7 × 10⁻¹⁵ m | Pass |
| Calibration at HOME: FK against the simulated pad | 0.003 mm | Pass |
| Elbow over every waypoint stays inside 30° to 160° | 82.0° to 133.8° | Pass |
| Robot contacts, every step of the run | 0 samples | Pass |

Run them with `cd tests; run_all_checks` (MATLAB or GNU Octave).

## Station

<p align="center"><img src="docs/media/station_overview.jpg" alt="The whole station" width="100%"></p>

<table>
  <tr>
    <td width="33%"><img src="docs/media/station_line_from_tester.jpg" alt="The line from the tester end"><br><b>The line</b><br><sub>Tester & sorter, conveyor, UR5e, layup table, stringer.</sub></td>
    <td width="33%"><img src="docs/media/station_front_medium.jpg" alt="Robot zone from the walkway"><br><b>Cobot zone</b><br><sub>Hazard tape, laser scanners and E-stops instead of a fence.</sub></td>
    <td width="33%"><img src="docs/media/station_top_three.jpg" alt="Layup seen from above"><br><b>Layup table</b><br><sub>The glass, its grid marks and the transfer belts.</sub></td>
  </tr>
  <tr>
    <td><img src="docs/media/station_back_view.jpg" alt="Behind the line"><br><b>Logistics</b><br><sub>Glass cart, cell crates, forklift aisle, pallets.</sub></td>
    <td><img src="docs/media/station_finished.jpg" alt="Finished module"><br><b>Finished module</b><br><sub>Six cells, every orientation mark aligned.</sub></td>
    <td><img src="docs/media/station_last_cell.jpg" alt="The last cell placed"><br><b>Last cell</b><br><sub>The arm leaves the glass on its way HOME.</sub></td>
  </tr>
</table>

The UR5e and the factory props come from Webots R2025a. The aluminium frames, machine housings and all signs were
made for this project (`tools/make_cad_and_signs.py`).

## Run it

**You need:** Webots R2025a, and MATLAB with the free *MinGW-w64 C/C++/Fortran Compiler* add-on, installed in the
MATLAB version that Webots starts. No internet is needed: every model and texture is in `webots/assets`.

| Goal | Do this |
|---|---|
| Watch the station | Double-click `run_simulation.bat`, or open `webots/worlds/solar_cell_layup.wbt` and press **Run**. MATLAB takes 10 to 30 s to start. |
| Read the results | `webots/controllers/layup_matlab/results/results.txt`, then `main_04_results` in MATLAB |
| Try an experiment | Put its name (e.g. `E2_fast`) on the first line of `webots/controllers/layup_matlab/experiment.txt`, reload the world, press **Run** |
| Repeat the calculations | In MATLAB: `cd matlab`, then `main_01_fk_verification`, `main_02_ik_waypoints`, `main_03_trajectory` |
| Run only the checks | In MATLAB: `cd tests`, then `run_all_checks` |
| Change a number | Edit `matlab/ur5e_params.m`, then `cd matlab; export_station_table; build_world` and reload the world |

> [!IMPORTANT]
> Never edit or save the `.wbt` world by hand: `build_world` writes it from `ur5e_params.m`. A file saved with
> PowerShell `Set-Content -Encoding utf8` gets a BOM, and Webots can no longer open it.

<details>
<summary><b>Troubleshooting</b></summary>

<br>

| Problem | Fix |
|---|---|
| `Error using loadlibrary: Supported compiler not detected` | The MATLAB that Webots starts has no compiler. Install the MinGW-w64 add-on in that version, or set Webots → Tools → Preferences → General → MATLAB command to the version that has it. |
| `Port 1234 is already in use` | Another Webots is running. Close it first. |
| After Reset: `Could not find file protofile_matlab_....h` | Close Webots, run `delete(fullfile(tempdir, 'protofile_matlab_*'))` in MATLAB, open the world again. `run_simulation.bat` does this for you. |
| `Permission denied` on `libController_thunk_pcwin64.dll` | The previous MATLAB was still closing. Wait 5 s, or delete `libController_thunk_*` in `tempdir`. |
| results.txt says `Calibration ... FAIL` | The robot is not the UR5e, or `PAD_TCP` left the toolSlot. Run `build_world` again. |
| Screenshots are black | Keep the Webots window visible while it runs. |

</details>

<details>
<summary><b>Repository layout</b></summary>

<br>

| Folder | Content |
|---|---|
| `matlab/` | Station table, D-H, FK, IK, motion planner, cycle prediction, world generator |
| `webots/controllers/layup_matlab/` | The MATLAB controller: robot program, conveyor PLC, vacuum, logging, collision watch |
| `webots/worlds/`, `webots/assets/` | The generated world and local copies of every model and texture |
| `calculations/` | Hand calculations before the simulation, results and analysis of every experiment after it |
| `tests/` | `run_all_checks.m`: kinematics, IK branches, trajectories, world, reachability |
| `tools/` | CAD meshes and signs, asset copier, MATLAB link check, the scripts that make this page's media |
| `docs/media/` | Images and videos on this page |

</details>

## Limits

| Simplification | What it means |
|---|---|
| The vacuum grip is not a force model | The cell is attached to the pad while the vacuum is on. Suction force, slipping and cell bending are not tested. |
| Placement error is a simulator value | It comes from the motors settling. A real UR5e adds ±0.03 mm repeatability, plus calibration and vision errors. |
| FK against the moving pad reads about 2 mm | Sampled while the arm moves, so it includes the motors' lag. At rest the gap is 0.003 mm. |
| Cells arrive one by one | A real layup robot often handles whole strings with a multi-cup gripper, for much higher output. |
| The transfer is an animation | The glass moves into the stringer on a smooth profile; it is not part of the measured cycle. |
| Wall boards are decoration | The figures on the shift board in the hall are made up. |

## References

1. M. W. Spong, S. Hutchinson, M. Vidyasagar, *Robot Modeling and Control*, 2nd ed., Wiley, 2020.
2. Universal Robots, [D-H parameters for calculations of kinematics and dynamics](https://www.universal-robots.com/articles/ur/application-installation/dh-parameters-for-calculations-of-kinematics-and-dynamics/).
3. K. P. Hawkins, *Analytic Inverse Kinematics for the Universal Robots UR-5/UR-10 Arms*, Georgia Institute of Technology, 2013.
4. Cyberbotics, [Webots documentation](https://cyberbotics.com/doc/guide/index).

<p align="center"><sub>Group 9, KKMM4843 Manufacturing Automation, Universiti Kebangsaan Malaysia. Webots models keep their original licences (Cyberbotics, Apache 2.0, CC BY-NC 4.0).</sub></p>
