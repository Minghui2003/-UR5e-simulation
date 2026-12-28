<p align="center">
  <img src="docs/media/hero.jpg" alt="UR5e solar cell layup: Station 3" width="100%">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/robot-UR5e%206--DOF%20cobot-111114?style=flat-square">
  <img src="https://img.shields.io/badge/simulator-Webots%20R2025a-111114?style=flat-square">
  <img src="https://img.shields.io/badge/controller-MATLAB%20R2026-111114?style=flat-square">
  <img src="https://img.shields.io/badge/cycle-7.52%20s%20%2F%20cell-FF5D7A?style=flat-square">
  <img src="https://img.shields.io/badge/collisions-0-FF5D7A?style=flat-square">
  <img src="https://img.shields.io/badge/placement%20error-0.005%20mm-FF5D7A?style=flat-square">
</p>

<h3 align="center">6-DOF UR5e Robot Simulation for Solar Cell Layup in a PV Module Assembly Line</h3>
<p align="center">KKMM4843 Manufacturing Automation &nbsp;·&nbsp; Group 9 &nbsp;·&nbsp; Universiti Kebangsaan Malaysia</p>

---

A Universal Robots **UR5e** picks half-cut solar cells (182 × 91 mm) off a conveyor, turns each
one 90°, and lays a **2 × 3 module** on the glass with 2 mm gaps. The finished glass then rolls on
to the stringer. It runs in **Webots R2025a** and is driven by **MATLAB** using **our own D-H
kinematics**, so the equations in the report are the code that moves the robot.

## At a glance

| | | | |
|:---:|:---:|:---:|:---:|
| **7.52 s**<br><sub>per cell (target ≤ 8 s)</sub> | **0.005 mm**<br><sub>max placement error (target ≤ 0.5 mm)</sub> | **0.11°**<br><sub>Webots vs MATLAB joint difference</sub> | **0**<br><sub>collisions, start-up included</sub> |
| **6 / 6**<br><sub>cells placed, every experiment</sub> | **±30°**<br><sub>incoming twist corrected</sub> | **8**<br><sub>experiments, all reproducible (seed 1)</sub> | **0 MB**<br><sub>downloads: opens offline</sub> |

## The film

<p align="center">
  <a href="docs/media/station3_film.mp4"><img src="docs/media/station3_film.gif" alt="Full simulation, multi-angle" width="100%"></a>
  <br><sub>Full layup, nine camera angles, recorded in Webots (24 s time-lapse of the 63 s run). <b>Click for the HD video</b> (<code>docs/media/station3_film.mp4</code>, 1280 × 720).</sub>
</p>

---

## 01 · The station

Station 3 of a PV module line. Cells flow from left to right, and the cobot works without a fence.

```mermaid
flowchart LR
  T["Cell tester<br/>& sorter"] -->|"belt 0.35 m/s"| PE(["Photo-eye<br/>READY"])
  PE --> R{{"UR5e + vacuum pad<br/>pick, turn 90°, place"}}
  R -->|"6 cells, 2 x 3"| G["Layup table<br/>module glass"]
  G -->|"transfer belts"| O["Outfeed rollers"] --> S["Stringer"]
  R -. "PICKED: feed next cell" .-> T
```

<p align="center"><img src="docs/media/still_s09_overview.jpg" width="100%" alt="Station overview"></p>

| Zone | What is there |
|---|---|
| **Line** | Cell tester & sorter → infeed conveyor with photo-eye → UR5e on its pedestal → layup table with transfer belts → outfeed rollers → stringer |
| **Front** | Green walkway, the operator at the HMI with an E-stop, shift board, control cabinet with UR control box, teach pendant and stack light |
| **Behind** | Material staging (glass-sheet cart, cell crates), forklift aisle, pallet stacks |
| **Safety** | Two safety laser area scanners, hazard tape around the cobot zone, E-stops on the HMI and conveyor, ISO 7010-style signs and floor stencils |

## 02 · Gallery: from close-up to the whole line

<table>
<tr>
<td width="50%"><img src="docs/media/still_s01_macro_pick.jpg"><br><sub><b>Pick.</b> The suction pad lands on the cell's top face, 1 mm above its centre.</sub></td>
<td width="50%"><img src="docs/media/still_s02_photo_eye.jpg"><br><sub><b>Photo-eye.</b> The cell breaks the red beam; the belt stops and signals READY.</sub></td>
</tr>
<tr>
<td><img src="docs/media/still_s03_tester_outlet.jpg"><br><sub><b>Where cells come from.</b> Each cell leaves the tester through its outlet slot.</sub></td>
<td><img src="docs/media/still_s05_place_close.jpg"><br><sub><b>Place.</b> Straight down at 0.20 m/s with a quintic profile: zero speed at contact.</sub></td>
</tr>
<tr>
<td><img src="docs/media/still_s04_swing.jpg"><br><sub><b>Swing.</b> A joint-space move turns the cell 90° minus its twist on the way.</sub></td>
<td><img src="docs/media/still_finished_top.jpg"><br><sub><b>Finished module.</b> 2 × 3 cells, 2 mm gaps, every orientation mark aligned (laptop run).</sub></td>
</tr>
<tr>
<td><img src="docs/media/still_s08_front_medium.jpg"><br><sub><b>From the walkway.</b> Conveyor, robot and layup table inside the taped cobot zone.</sub></td>
<td><img src="docs/media/still_s12_module_rollers.jpg"><br><sub><b>Next station.</b> The glass rolls over the outfeed into the stringer.</sub></td>
</tr>
<tr>
<td><img src="docs/media/still_s10_line_from_tester.jpg"><br><sub><b>The line</b>, seen from the tester end.</sub></td>
<td><img src="docs/media/still_s13_back_view.jpg"><br><sub><b>Behind the line:</b> staging, forklift aisle, hall.</sub></td>
</tr>
<tr>
<td><img src="docs/media/still_s07_top_three.jpg"><br><sub><b>Mid-layup from above:</b> the arm reaching for the third position.</sub></td>
<td><img src="docs/media/still_s11_top_six.jpg"><br><sub><b>Last cell placed:</b> the arm leaves the glass on its way HOME.</sub></td>
</tr>
</table>

## 03 · How it moves

Each cell takes **8 motions**. Joint moves and straight moves both follow a **quintic** profile, so
speed and acceleration are zero at both ends. MATLAB (`plan_cycle.m`) plans the cycle, and Webots
runs the same plan, so the predicted and measured times can be compared directly.

<p align="center"><img src="docs/media/chart_cycle_timeline.png" width="100%"></p>

<table>
<tr>
<td width="48%"><img src="docs/media/chart_tcp_path.png"></td>
<td width="52%"><img src="docs/media/chart_joints.png"><br><br>
<sub>The joint chart shows the controller's choices: <b>q5 stays at −90°</b> (pad always down, so
the wrist singularity at q5 = 0 cannot happen), <b>q1</b> swings between the belt (~114°) and the
glass (~200°), and <b>q6</b> turns each cell by 90° minus its incoming twist.</sub></td>
</tr>
</table>

```mermaid
sequenceDiagram
  participant PLC as Conveyor PLC
  participant R as UR5e program (MATLAB)
  participant W as Webots
  PLC->>W: move cell along belt
  W-->>PLC: front edge breaks photo-eye
  PLC->>R: READY n
  R->>R: read cell pose, plan_cycle (IK for 6 waypoints)
  R->>W: pre-pick, pick, vacuum ON
  R->>PLC: PICKED n (lift starts)
  PLC->>W: feed cell n+1 while the robot places
  R->>W: lift, swing + turn, place, vacuum OFF, retract
  R->>R: log cycle, error, FK vs measured, collisions
```

## 04 · The maths

**D-H model**, standard convention, A<sub>i</sub> = Rz(θ<sub>i</sub>) · Tz(d<sub>i</sub>) · Tx(a<sub>i</sub>) · Rx(α<sub>i</sub>), tool = Tz(0.100 m):

| i | d (m) | a (m) | α | Joint |
|:-:|---:|---:|---:|---|
| 1 | 0.1625 | 0 | 90° | shoulder pan |
| 2 | 0 | −0.425 | 0 | shoulder lift |
| 3 | 0 | −0.3922 | 0 | elbow |
| 4 | 0.1333 | 0 | 90° | wrist 1 |
| 5 | 0.0997 | 0 | −90° | wrist 2 |
| 6 | 0.0996 | 0 | 0 | wrist 3 (flange) |

- **Forward kinematics:** at HOME, q = (0, −90, 90, −90, −90, 0)° gives the pad at
  **p = (−0.4919, −0.1333, 0.3879) m**, pointing straight down (`main_01_fk_verification.m`).
- **Inverse kinematics:** the general solver finds all **8** solutions (`ur5e_ik.m`). The robot uses
  one fixed branch: shoulder +1, elbow up, q5 = −90° (`ur5e_ik_down.m`). FK(IK) agrees to 10⁻¹⁴ m
  over 1000 random poses (`check_kinematics.m`).
- **Checked against Webots itself:** the arm was rebuilt from the Webots `UR5e.proto` joint data
  (`webots_proto_fk.m`). Three findings:
  - The base frame is turned **180°** from the D-H frame.
  - The tool axis is the toolSlot's **+y** axis.
  - Webots rounds the link lengths to 1 mm. The controller uses these as-built lengths, which
    match the simulated robot to 0.0004 mm, like a real robot's factory calibration.
- Hand working, step by step: `calculations/SUMMARY_team_step_by_step.md`.

## 05 · Results

Every experiment ran in real Webots R2025a, 6 cells each, seed 1. The laptop MATLAB runs give the same numbers.

<p align="center"><img src="docs/media/chart_cycle_time.png" width="100%"></p>

| Experiment | Speeds | Predicted cycle (s) | Measured cycle (s) | Cells/min | Max position error (mm) | Max angle error (°) | Collisions |
|---|---|---:|---:|---:|---:|---:|---:|
| E1_baseline | 1.5 rad/s, 0.10 m/s | 12.94 | 13.03 | 4.61 | 0.001 | 0.000 | 0 |
| **E2_medium** (default) | 2.5 rad/s, 0.20 m/s | 7.37 | **7.52** | 7.98 | 0.005 | 0.000 | 0 |
| E2_fast | 3.0 rad/s, 0.25 m/s | 7.00 | 7.18 | 8.36 | 0.007 | 0.000 | 0 |
| E3_twist30 | medium, twist up to ±30° | 7.37 | 7.51 | 7.99 | 0.008 | 0.000 | 0 |

<table>
<tr>
<td width="50%"><img src="docs/media/chart_accuracy.png"></td>
<td width="50%"><img src="docs/media/chart_closed_loop.png"></td>
</tr>
</table>

**What the numbers say**
- **Medium speed meets the 8 s takt.** E2_fast is only 0.3 s quicker because the conveyor, not the
  robot, then sets the pace: the next cell is fed only after the robot lifts the previous one.
- **Prediction ≈ measurement.** The 0.1–0.15 s difference is the settling wait before the vacuum
  switches on or off.
- **Accuracy:** the worst error is over 60× inside the 0.5 mm target. In the simulation a motor
  holds its position perfectly once settled. A real UR5e adds ±0.03 mm repeatability, plus
  calibration, vision and cell-handling errors.
- **Twist and layout:** twists up to ±30° are corrected at no cost in time. A 3 mm gap or glass
  moved 50 mm only needs a change in `ur5e_params.m`.

Per-experiment data and analyses: `calculations/2_post_simulation/`. Laptop video of E3_twist30:
`calculations/2_post_simulation/E3_twist30/E3_twist30_layup.mp4`.

## 06 · Safety by design

Cobots usually work without a fence, so the cell is guarded the way a real UR application is.
Two **safety laser area scanners** cover the zone (set `showFields = true` in `build_world.m` to
draw their fields). Around them:
- yellow/black **hazard tape** and the stencil "ROBOT AREA – KEEP OUT";
- **E-stops** on the HMI and on the conveyor;
- a **stack light** (green working, amber waiting, red fault);
- ISO 7010-style signs: cobot caution, safety glasses, no entry, ESD area, pinch point, forklift,
  fire extinguisher, first aid.

The controller also **checks the robot's contact points throughout the run**. A clean run logs
`0 sample(s) with contact`.

## 07 · Run it

1. **Install once:**
   - **MATLAB** with the free add-on *MATLAB Support for MinGW-w64 C/C++/Fortran Compiler*.
     Install it in the MATLAB version that Webots starts. Check with `mex -setup C`.
   - **Webots R2025a**.
2. **Check the maths** in MATLAB: `cd tests; run_all_checks`. Every line must say PASS.
3. **Run:**
   - Double-click **`run_simulation.bat`**. It updates the project, clears MATLAB's cached Webots
     files, checks that no other Webots is open, then opens the world and starts it.
   - Or open `webots/worlds/solar_cell_layup.wbt` in Webots and press **Run**.
4. **Read the results** in `webots/controllers/layup_matlab/results/results.txt`, then run
   `main_04_results` in MATLAB for statistics.

**Experiments:** put a name on the first line of `webots/controllers/layup_matlab/experiment.txt`,
then reload the world and press Run.

| Name | What changes |
|---|---|
| `E1_baseline` | the manual's slow speeds: 1.5 rad/s, 0.10 m/s |
| `E2_medium` (default) / `E2_fast` | 2.5 rad/s + 0.20 m/s / 3.0 rad/s + 0.25 m/s |
| `E3_twist0` / `E3_twist20` / `E3_twist30` | incoming twist 0 / ±20 / ±30° |
| `E4a_gap3` / `E4b_glassX50` | 3 mm gap / glass moved 50 mm in +x |

**To change a number:** edit `matlab/ur5e_params.m`, then in MATLAB run
`cd matlab; export_station_table; build_world`, and reload the world. Never edit the `.wbt` by
hand, and never save it with PowerShell `Set-Content -Encoding utf8`, which adds a BOM that breaks it.

## 08 · Repository map

| Folder | Main purpose |
|---|---|
| `matlab/` | **The maths:** `ur5e_params.m` (every number), `ur5e_fk.m`, `ur5e_ik.m`, `ur5e_ik_down.m`, `plan_cycle.m`, `main_01`–`main_04`, `build_world.m` |
| `webots/controllers/layup_matlab/` | **The robot program:** `run_layup.m` (sequence, motion, conveyor PLC, vacuum, logging, collision watch, transfer) |
| `webots/worlds/`, `webots/assets/` | The world (generated) and local copies of every model and texture (opens offline) |
| `calculations/` | Pre-simulation hand calculations and post-simulation results per experiment |
| `docs/` | Station table, images and the media for this page |
| `tools/` | CAD meshes and signs, asset copier, hero and chart generators, MATLAB link check |
| `tests/` | `run_all_checks.m`: offline checks (kinematics, IK branches, trajectories, world, reachability) |

<details>
<summary><b>Troubleshooting</b></summary>

| Problem | Fix |
|---|---|
| `Error using loadlibrary: Supported compiler not detected` | The MATLAB that **Webots** starts (console line `Starting controller: "...\R20xxx\..."`) has no compiler. Install the MinGW-w64 add-on in that version, or set Webots → Tools → Preferences → General → MATLAB command to the version that has it. |
| `Port 1234 is already in use` | Another Webots is running. Close it (PowerShell: `Stop-Process -Name webots-bin, webotsw`). |
| Works once, then after Reset: `Could not find file protofile_matlab_....h` | Close Webots, run `delete(fullfile(tempdir, 'protofile_matlab_*'))` in MATLAB, then open the world again. `run_simulation.bat` does this for you. |
| `Permission denied` building `libController_thunk_pcwin64.dll` | The previous MATLAB was still closing. Wait 5 s, or run `delete(fullfile(tempdir, 'libController_thunk_*'))`. |
| A model or texture "Unable to find resource" | `webots/assets` is incomplete. Pull again, or run `python tools/vendor_webots_assets.py` once. |
| results.txt says `Calibration ... FAIL` | The robot is not the UR5e, or `PAD_TCP` left the toolSlot. Run `build_world` again. |
| Screenshots are black | Keep the Webots window visible while it runs. |

</details>

<details>
<summary><b>Differences from the project manual</b></summary>

- The controller is **MATLAB** (the starter code used Python), and the conveyor PLC runs inside it.
- The controller uses the **as-built** D-H lengths of the Webots model and calibrates the 180° base
  yaw itself at HOME.
- **6 cells (2 × 3)** instead of 12 (2 × 6). To go back, set `P.cols = 6` and `P.glassSize = [0.60 0.42]`.
- **Medium speed is the default.** The manual's slow speeds are experiment `E1_baseline`.
- Cells come **out of the cell tester** (the belt starts at x = −1.45 m and runs at 0.35 m/s).
- The world sets `CFM 1e-7`. With the default, the arm sagged 0.35 mm under gravity.

</details>

## Limits and future work

- The vacuum is modelled by attaching the cell to the pad. Cells are rigid and 2 mm thick. There is
  no vision noise, and the robot handles single cells rather than whole strings.
- **Next steps:** Webots' VacuumGripper with real contact, ROS 2 (`webots_ros2`) to drive a real UR5e,
  and a multi-cup string gripper to raise throughput.

<sub>Media on this page are renders of this repository's own Webots world (a camera robot added to a
temporary copy of the world). The hero and charts come from `tools/make_hero.py` and `tools/make_charts.py`.
Webots models keep their original licences (Cyberbotics, Apache 2.0, CC BY-NC 4.0).</sub>
