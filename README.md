<p align="center"><img src="docs/media/banner.jpg" alt="Solar cell layup by a 6-axis cobot. The UR5e stands in front of a pink sun; six rays show its six joint angles." width="100%"></p>

Every solar panel starts as a bare sheet of glass. Before the cells are soldered into strings and laminated, someone
or something has to lay them down, the right way round, a couple of millimetres apart. This project gives that job
to a **UR5e** cobot in **Webots R2025a**. The robot is driven by kinematics we derived ourselves and coded in
**MATLAB**: the equations in this page are the ones that move the arm.

> **The short version:** six cells laid in a 2 × 3 module, **7.52 s per cell** against an 8 s takt, worst placement
> error **0.005 mm**, Webots within **0.11°** of the MATLAB plan, **zero collisions**.

## The team

**Group 9**, Manufacturing Automation, Universiti Kebangsaan Malaysia, Semester I 2026/2027

| Name | Matric no. |
|---|:-:|
| **Wong Ming Hui** | A202101 |
| Ahmad Nur Haikal bin Ahmad Malekki | A202944 |
| Alia Nadhira binti Rosafendi | A203653 |
| Martinez Vazquez Jorge | A223045 |

**Lecturer:** Prof. Madya Ir. Dr. Rizauddin bin Ramli

## Watch it run

<p align="center"><a href="docs/media/film.mp4"><img src="docs/media/film_preview.webp" alt="The full run, ten camera angles, with captions" width="100%"></a></p>
<p align="center"><sub>The whole 63 s run in 24 s, ten camera angles, one caption per shot. Click for the HD film (<code>docs/media/film.mp4</code>).</sub></p>

## Six cameras on the arm

Six telephoto cameras (about a 93 mm lens each) stand around the cell and **follow the arm** through the whole run,
so every pick, turn and place is seen from six sides at the same moment.

<p align="center"><a href="docs/media/multiview.mp4"><img src="docs/media/multiview_preview.webp" alt="The whole run from six tracking telephoto cameras at once" width="100%"></a></p>
<p align="center"><sub>The full run, all six cameras in sync. Click for the HD version (<code>docs/media/multiview.mp4</code>).</sub></p>

**One cycle from each angle** (cell 3, from READY to retract):

<table>
  <tr>
    <td width="33%"><img src="docs/media/angle_cam0.webp" alt="Front"><br><sub><b>Front.</b> The whole arm: shoulder, elbow and wrists working together.</sub></td>
    <td width="33%"><img src="docs/media/angle_cam1.webp" alt="Behind the glass"><br><sub><b>Behind the glass.</b> The cell coming towards the camera, onto the module.</sub></td>
    <td width="33%"><img src="docs/media/angle_cam2.webp" alt="Across the belt"><br><sub><b>Across the belt.</b> The pick seen along the conveyor.</sub></td>
  </tr>
  <tr>
    <td><img src="docs/media/angle_cam3.webp" alt="High rear"><br><sub><b>High rear.</b> The base swing from the belt to the glass.</sub></td>
    <td><img src="docs/media/angle_cam4.webp" alt="Overhead"><br><sub><b>Overhead.</b> Wrist 3 turning the cell 90° on the way.</sub></td>
    <td><img src="docs/media/angle_cam5.webp" alt="Low front"><br><sub><b>Low front.</b> The straight-down place at table height.</sub></td>
  </tr>
</table>

<p align="center"><img src="docs/media/moments.jpg" alt="Four moments of the task, each seen by the six cameras at the same instant" width="100%"></p>

## Meet the robot

<p align="center"><img src="docs/media/joint_gauges.jpg" alt="Six gauges: how much of each joint's range the task uses" width="100%"></p>

| | UR5e (Universal Robots data sheet) | What this task asks of it |
|---|---|---|
| Joints | 6 rotating joints, each ±360° | 5 move, wrist 2 stays locked at −90° so the pad always faces down |
| Reach | 850 mm | every target lies 0.44 to 0.70 m from the base axis |
| Payload | 5 kg | one 6 g cell on a suction pad |
| Joint speed | up to 180 °/s | capped at 2.5 rad/s (143 °/s); peak measured 141 °/s |
| Tool speed | up to 1 m/s | straight moves at 0.20 m/s, the last part of each place slows to zero |
| Repeatability | ±0.03 mm (ISO 9283) | simulated placement error 0.005 mm |
| Weight, footprint | 20.6 kg, Ø 149 mm | stands on a 0.75 m pedestal beside the belt |
| Safety | built-in force/torque sensing, collaborative | no fence: laser scanners, E-stops and taped zone around it |

## The run, cell by cell

<p align="center"><img src="docs/media/module_report.jpg" alt="The six cells in their 2 x 3 layout, each with its cycle time, placement error and incoming twist, next to the station's report label" width="100%"></p>

The picture is the module itself, drawn from the run's `results.csv`. Each cell shows how long it took, how far it
landed from its target, and how twisted it arrived on the belt (the robot cancels that twist on the way). Cell 1 is
slower because it includes the first cell's ride out of the tester. On the right is the station's report label, the
way a real module carries a nameplate on its back.

## How a cell travels

<p align="center"><img src="docs/media/process_string.jpg" alt="Six steps threaded on a pink ribbon: feed, detect, pick, turn, place, transfer" width="100%"></p>

The ribbon is a nod to the tabbing wire that will later string these cells together. Feeding runs **in parallel**
with the robot: the conveyor PLC sends the next cell as soon as the robot lifts the current one, so the belt rarely
keeps the arm waiting.

## One cell in 7.45 seconds

<p align="center"><img src="docs/media/cycle_dial.jpg" alt="A dial showing the eight motions of one cycle, sized by time, inside the 8 second takt ring" width="100%"></p>

Every move follows a **quintic** profile, so speed and acceleration are zero at both ends and the cell touches the
glass at zero speed. The same plan is used twice:

```mermaid
flowchart LR
  P["ur5e_params.m<br/>every number"] --> K["Kinematics<br/>FK · IK"] --> C["plan_cycle.m<br/>8 quintic moves"]
  C --> M["MATLAB: predict_layup.m<br/>7.37 s predicted"]
  C --> W["Webots: run_layup.m<br/>7.52 s measured"]
```

The 0.15 s difference is the settling wait before each vacuum switch, which the prediction leaves out.

## The maths

<table>
  <tr>
    <td width="44%"><img src="docs/media/chart_tcp_path.png" alt="Path of the suction pad over the station, top view"></td>
    <td>

**D-H table** (standard convention, official UR5e values)

| i | d (m) | a (m) | α | θ |
|:-:|--:|--:|--:|:--|
| 1 | 0.1625 | 0 | 90° | q₁ |
| 2 | 0 | −0.425 | 0 | q₂ |
| 3 | 0 | −0.3922 | 0 | q₃ |
| 4 | 0.1333 | 0 | 90° | q₄ |
| 5 | 0.0997 | 0 | −90° | q₅ |
| 6 | 0.0996 | 0 | 0 | q₆ |

The pad sits 0.100 m beyond frame 6. Webots builds the arm with lengths rounded to 1 mm, so the controller uses
those **as-built** numbers (d₁ 0.163, d₄ 0.134, d₅ = d₆ 0.100, a₃ −0.392), like a factory calibration.

</td>
  </tr>
</table>

**Forward kinematics.** Multiply the six link matrices, then add the pad:

```math
T_0^{\,pad} = A_1 A_2 A_3 A_4 A_5 A_6\, T_z(0.100),\qquad
A_i = R_z(\theta_i)\,T_z(d_i)\,T_x(a_i)\,R_x(\alpha_i)
```

At HOME, q = (0, −90, 90, −90, −90, 0)°, this puts the pad at **(−0.4919, −0.1333, 0.3879) m**, pointing down.

**Inverse kinematics.** Because the pad always points straight down, q₅ stays at −90° and the rest is planar
geometry. One branch is used: shoulder +1, elbow up.

| Step | Find | From |
|:-:|---|---|
| 1 | flange point and its distance | $f = (x,\ y,\ z + 0.100),\ \ r = \sqrt{f_x^2 + f_y^2}$ |
| 2 | base angle | $q_1 = \mathrm{atan2}(f_y, f_x) + \arccos(d_4 / r) + 90^\circ$ |
| 3 | position in the arm's plane | $X = f_x\cos q_1 + f_y\sin q_1 + d_5,\quad Z = f_z + d_6 - d_1$ |
| 4 | elbow, cosine rule | $\cos q_3 = \dfrac{X^2 + Z^2 - a_2^2 - a_3^2}{2 a_2 a_3}$ |
| 5 | shoulder | $q_2 = \mathrm{atan2}(Z, X) - \mathrm{atan2}(a_3\sin q_3,\ a_2 + a_3\cos q_3)$ |
| 6 | wrist, keep the pad level and turn the cell | $q_4 = -90^\circ - q_2 - q_3,\quad q_5 = -90^\circ,\quad q_6 = q_1 - \psi + 90^\circ$ |

ψ is the cell's yaw on the glass. With q₅ held at −90°, the wrist singularity (q₅ = 0) can never occur. A general
solver (`ur5e_ik.m`) that finds all eight UR solutions is used to cross-check every answer.

<details>
<summary><b>Worked by hand: cell 1</b></summary>

<br>

Target (0.357, 0.442, 0.002) m, yaw ψ = 90°, nominal table.

1. Flange (0.357, 0.442, 0.102), r = √(0.127449 + 0.195364) = **0.5682 m**
2. q₁ = 51.072 + 76.431 + 90 = 217.50° → **−142.50°**
3. X = 0.357(−0.7933) + 0.442(−0.6088) + 0.0997 = **−0.4526 m**, Z = 0.102 + 0.0996 − 0.1625 = **0.0391 m**
4. cos q₃ = (0.20638 − 0.33444) / 0.33337 = −0.3841 → q₃ = **112.59°**
5. q₂ = 175.063 − (−127.148) = 302.21° → **−57.79°**
6. q₄ = −90 + 57.79 − 112.59 = **−144.80°**, q₅ = **−90°**, q₆ = **−142.50°**

FK of these angles returns (0.357, 0.442, 0.002) m with RPY (180, 0, 90)°. The controller's as-built table gives
(−142.57, −57.79, 112.65, −144.87, −90.00, −142.57)°. All six cells: `calculations/1_pre_simulation/02_ik_cell_targets.md`.

</details>

### Is the maths right?

| Claim | How we tested it | Worst case |
|---|---|--:|
| Our HOME pose matches the manual's hand calculation | compare 0T6 entry by entry | 2.0 × 10⁻⁵ |
| Our D-H model *is* the Webots robot | rebuild the arm from the UR5e PROTO file, 500 random poses | 0.0004 mm |
| IK undoes FK | 1000 random poses, all solutions (7.1 per pose on average) | 5.0 × 10⁻¹⁴ m |
| The pad-down shortcut is one of the eight general answers | all 336 layup poses | 1.7 × 10⁻¹⁵ m |
| The simulated robot agrees at start-up | FK against the measured pad at HOME | 0.003 mm |
| The elbow stays in a safe range | every waypoint, limit 30° to 160° | 82.0° to 133.8° |
| Nothing touches anything | robot contact points, every step of the run | 0 |

All of it runs with `cd tests; run_all_checks`, in MATLAB or GNU Octave.

## Speed and accuracy

<table>
  <tr>
    <td width="50%"><img src="docs/media/chart_cycle_time.png" alt="Cycle time per experiment"></td>
    <td width="50%"><img src="docs/media/chart_accuracy.png" alt="Placement error per experiment"></td>
  </tr>
  <tr>
    <td><img src="docs/media/chart_joints.png" alt="Joint angles over the run"></td>
    <td><img src="docs/media/chart_closed_loop.png" alt="Measured minus planned joint angles"></td>
  </tr>
</table>

| Experiment | What changes | Predicted | Simulated | Worst error | Collisions |
|---|---|--:|--:|--:|:-:|
| E1_baseline | the manual's slow speeds, 1.5 rad/s and 0.10 m/s | 12.94 s | 13.03 s | 0.001 mm | 0 |
| **E2_medium** | **default**, 2.5 rad/s and 0.20 m/s | 7.37 s | **7.52 s** | 0.005 mm | 0 |
| E2_fast | 3.0 rad/s and 0.25 m/s | 7.00 s | 7.18 s | 0.007 mm | 0 |
| E3_twist30 | default speeds, cells twisted more on the belt (random, within ±30°) | 7.37 s | 7.51 s | 0.008 mm | 0 |

What stands out:

- **Going faster barely helps.** E2_fast saves 0.3 s, because the conveyor becomes the bottleneck: the next cell
  is only fed once the robot has lifted the last one.
- **Twist is free.** Correcting up to 27.6° costs no time, because wrist 3 turns during a move the arm makes anyway.
- **The joints follow the plan.** At every place pose, Webots and MATLAB differ by at most 0.11°.

### The cells arrive twisted on purpose

Real cells never reach the robot perfectly straight, so the simulation gives every cell a random twist on the conveyor.
The ±30° is the angle of the **cell**, not a 30° turn of the robot. Joint 6 (wrist 3) turns each cell straight before
it is placed.

| Run | Twist allowed | Cell 1 | Cell 2 | Cell 3 | Cell 4 | Cell 5 | Cell 6 | Largest |
|---|:-:|--:|--:|--:|--:|--:|--:|--:|
| E1_baseline, E2_medium, E2_fast | ±10° | −2.4° | +1.8° | +1.6° | +9.2° | +4.8° | +2.0° | **9.2°** |
| E3_twist30 | ±30° | −7.3° | +5.5° | +4.8° | +27.6° | +14.4° | +5.9° | **27.6°** |

Every cell in every run ends with an angle error of 0.000°. The photo-eye only detects that a cell has arrived. MATLAB
then reads the cell's position and angle directly from Webots, which assumes perfect vision. A real station would need
a camera for this.

## Inside the station

<p align="center"><img src="docs/media/station_wide.jpg" alt="The whole station: operator at the HMI, conveyor, UR5e, layup table and stringer" width="100%"></p>

The line runs left to right: cell tester & sorter, infeed conveyor with photo-eye, the UR5e on its pedestal,
the layup table with transfer belts, outfeed rollers, stringer. As on a real cobot cell there is **no fence**:
two safety laser scanners watch the zone, which is marked with hazard tape, and there are E-stops on the HMI and the
conveyor and a stack light on the cabinet. The aluminium frames, machine housings and every sign were generated
for this project (`tools/make_cad_and_signs.py`); the UR5e, the operator and the props come from Webots.

## Run it yourself

1. **Install** Webots R2025a and MATLAB with the free *MinGW-w64 C/C++/Fortran Compiler* add-on (in the MATLAB
   version that Webots starts). Nothing else is downloaded: every model and texture is in `webots/assets`.
2. **Check the maths:** in MATLAB, `cd tests`, then `run_all_checks`. Every line must say PASS.
3. **Run the station:** double-click `run_simulation.bat`, or open `webots/worlds/solar_cell_layup.wbt` and press
   **Run**. MATLAB needs 10 to 30 s to start.
4. **Read the result:** `webots/controllers/layup_matlab/results/results.txt`, then `main_04_results` in MATLAB.
5. **Try another experiment:** put its name (for example `E2_fast`) on the first line of
   `webots/controllers/layup_matlab/experiment.txt`, reload the world, press **Run**.

To change any number, edit `matlab/ur5e_params.m` and run `cd matlab; export_station_table; build_world`. The world
file is generated, so never edit it by hand; and never save it with PowerShell `Set-Content -Encoding utf8`, which
adds a BOM that Webots cannot read.

<details>
<summary><b>When something goes wrong</b></summary>

<br>

| You see | Do this |
|---|---|
| `Error using loadlibrary: Supported compiler not detected` | The MATLAB that Webots starts has no compiler. Install the MinGW-w64 add-on in that version, or point Webots → Tools → Preferences → General → MATLAB command at the version that has it. |
| `Port 1234 is already in use` | Another Webots is open. Close it first. |
| After Reset: `Could not find file protofile_matlab_....h` | Close Webots, run `delete(fullfile(tempdir, 'protofile_matlab_*'))` in MATLAB, open the world again. `run_simulation.bat` does this for you. |
| `Permission denied` on `libController_thunk_pcwin64.dll` | The previous MATLAB was still closing. Wait 5 s, or delete `libController_thunk_*` in `tempdir`. |
| results.txt says `Calibration ... FAIL` | The robot is not the UR5e, or `PAD_TCP` left the toolSlot. Run `build_world` again. |
| Screenshots are black | Keep the Webots window visible while it runs. |

</details>

<details>
<summary><b>Where things are</b></summary>

<br>

| Folder | What is inside |
|---|---|
| `matlab/` | Station table, D-H, FK, IK, motion planner, cycle prediction, world generator |
| `webots/controllers/layup_matlab/` | The MATLAB controller: robot program, conveyor PLC, vacuum, logging, collision watch |
| `webots/worlds/`, `webots/assets/` | The generated world, and local copies of every model and texture |
| `calculations/` | Hand calculations before the simulation; results and analysis of each experiment after it |
| `tests/` | `run_all_checks.m` |
| `tools/` | CAD meshes and signs, asset copier, MATLAB link check, and `make_media.py` / `make_charts.py` for this page |
| `docs/media/` | The pictures and the film on this page |

</details>

## What this simulation does not prove

- **The grip is ideal.** The cell is attached to the pad while the vacuum is on. Suction force, slipping and cell
  bending are not modelled.
- **The accuracy is a simulator's.** The 0.005 mm comes from motors settling in Webots. A real UR5e adds ±0.03 mm
  repeatability, plus calibration and vision errors.
- **FK against the moving pad reads about 2 mm.** That is sampled while the arm moves, so it includes the motors'
  lag; at rest the gap is 0.003 mm.
- **One cell at a time.** Production layup robots usually handle whole strings with multi-cup grippers.
- **The transfer is an animation.** The glass rolls into the stringer on a smooth profile, outside the measured cycle.
- **The wall boards are decoration.** Figures on the shift board in the hall are made up.

## References

1. M. W. Spong, S. Hutchinson, M. Vidyasagar, *Robot Modeling and Control*, 2nd ed., Wiley, 2020.
2. Universal Robots, [D-H parameters for calculations of kinematics and dynamics](https://www.universal-robots.com/articles/ur/application-installation/dh-parameters-for-calculations-of-kinematics-and-dynamics/).
3. K. P. Hawkins, *Analytic Inverse Kinematics for the Universal Robots UR-5/UR-10 Arms*, Georgia Institute of Technology, 2013.
4. Cyberbotics, [Webots documentation](https://cyberbotics.com/doc/guide/index).

<p align="center"><sub>Group 9 · KKMM4843 Manufacturing Automation · Universiti Kebangsaan Malaysia<br>Every picture and the film on this page are made from this repository's own Webots world and runs (<code>tools/make_media.py</code>). Webots models keep their original licences (Cyberbotics, Apache 2.0, CC BY-NC 4.0).</sub></p>
