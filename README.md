<p align="center">
  <img src="docs/images/banner.svg" alt="UR5e Solar Cell Layup Simulation" width="100%">
</p>

<p align="center">
  <a href="#simulation"><b>Simulation</b></a> &nbsp;✿&nbsp;
  <a href="#key-results"><b>Key results</b></a> &nbsp;✿&nbsp;
  <a href="#experiments"><b>Experiments</b></a> &nbsp;✿&nbsp;
  <a href="#method"><b>Method</b></a> &nbsp;✿&nbsp;
  <a href="#workcell"><b>Workcell</b></a> &nbsp;✿&nbsp;
  <a href="#reproduce"><b>Reproduce</b></a>
</p>

A UR5e cobot picks half-cut solar cells (182 × 91 mm) from a conveyor and lays them on the module glass in a
2 × 3 grid, turning each cell by 90°. The robot is driven by our own D-H kinematics in MATLAB, and the station is
simulated in Webots.

---

## Simulation

<p align="center">
  <a href="calculations/2_post_simulation/E3_twist30/E3_twist30_layup.mp4">
    <img src="docs/images/layup_preview.gif" alt="UR5e layup simulation" width="85%">
  </a>
  <br>
  <sub>Preview at about 6× speed · click for the full recording (87 s, 1280 × 720, experiment E3_twist30)</sub>
</p>

## Key results

<p align="center">
  <img src="docs/images/kpi.svg" alt="Key results" width="100%">
  <br>
  <sub>Default experiment E2_medium (2.5 rad/s, 0.20 m/s). Position and angle errors are the maximum over 6 cells; cycle time is the mean of cells 2-6.</sub>
</p>

## Experiments

| Experiment | Joint speed | Linear speed | Incoming twist | Predicted cycle | Measured cycle | Max position error | Status |
|:--|:--:|:--:|:--:|:--:|:--:|:--:|:--:|
| [**E1** baseline](calculations/2_post_simulation/E1_baseline/analysis.md) | 1.5 rad/s | 0.10 m/s | ±10° | 12.94 s | **13.03 s** | 0.0013 mm | ![Reference](https://img.shields.io/badge/REFERENCE-9C88D9?style=flat) |
| [**E2** medium](calculations/2_post_simulation/E2_medium/analysis.md) | 2.5 rad/s | 0.20 m/s | ±10° | 7.37 s | **7.52 s** | 0.0046 mm | ![Pass](https://img.shields.io/badge/PASS-3FB68B?style=flat) |
| [**E2** fast](calculations/2_post_simulation/E2_fast/analysis.md) | 3.0 rad/s | 0.25 m/s | ±10° | 7.00 s | **7.18 s** | 0.0069 mm | ![Pass](https://img.shields.io/badge/PASS-3FB68B?style=flat) |
| [**E3** twist 30°](calculations/2_post_simulation/E3_twist30/analysis.md) | 2.5 rad/s | 0.20 m/s | ±30° | 7.37 s | **7.51 s** | 0.0079 mm | ![Pass](https://img.shields.io/badge/PASS-3FB68B?style=flat) |

<sub>Targets: cycle ≤ 8.0 s · position ≤ 0.5 mm · angle ≤ 0.5° · 0 collisions. All four runs: angle error 0.000°, 0 collisions.
E1 uses the manual's slow reference speeds and is the comparison baseline. Click an experiment for its per-cell working.</sub>

<p align="center">
  <img src="docs/images/fig_results.png" alt="Cycle time and placement error per experiment" width="100%">
</p>

| Finding | Evidence |
|:--|:--|
| **Speed meets the target** | E1 → E2 medium: 13.03 s → 7.52 s per cell (−42 %) |
| **Conveyor limits further speed-up** | E2 fast saves only 0.34 s: the conveyor needs 5.0 s per cell |
| **Accuracy is independent of speed** | Position error 0.001 – 0.008 mm in every run (target 0.5 mm) |
| **Twist is corrected at no cost** | E3: twist up to +27.6° placed with 0.000° error at 7.51 s, using joint 6 only |
| **The model predicts the simulation** | MATLAB vs Webots within 0.7 – 2.6 % for every experiment |

## Method

<p align="center">
  <img src="docs/images/workflow.svg" alt="Project workflow" width="100%">
</p>

<p align="center">
  <img src="docs/images/verification.svg" alt="Hand calculation, MATLAB and Webots verification" width="100%">
</p>

| Stage | Output | Files |
|:--|:--|:--|
| D-H model and FK | Standard D-H, A = Rz(θ) Tz(d) Tx(a) Rx(α), tool 0.100 m | [`01_dh_and_fk.md`](calculations/1_pre_simulation/01_dh_and_fk.md) |
| Inverse kinematics | Joint angles for all 6 cell targets, checked with FK | [`02_ik_cell_targets.md`](calculations/1_pre_simulation/02_ik_cell_targets.md) |
| Cycle-time prediction | Quintic moves + conveyor model | [`04_cycle_time_prediction.md`](calculations/1_pre_simulation/04_cycle_time_prediction.md) |
| Simulation results | Per-cell results and analysis per experiment | [`2_post_simulation/`](calculations/2_post_simulation/) |
| Full hand working | Every number, step by step | [`SUMMARY_team_step_by_step.md`](calculations/SUMMARY_team_step_by_step.md) |

<sub>Every parameter lives in one file, <a href="matlab/ur5e_params.m"><code>matlab/ur5e_params.m</code></a>. MATLAB's prediction and the Webots controller share the same motion planner (<code>plan_cycle.m</code>).</sub>

## Workcell

```mermaid
flowchart LR
    A([Cell tester<br>and sorter]) --> B([Infeed conveyor<br>photo-eye stop])
    B --> C((UR5e<br>pick · turn · place))
    C --> D([Layup table<br>2 × 3 cells on glass])
    D --> E([Outfeed<br>rollers])
    E --> F([Stringer])
    classDef pink fill:#FFF1F5,stroke:#F8C3D3,color:#C2487A
    classDef lav fill:#F5F1FF,stroke:#D6CAF6,color:#6A4CB8
    classDef mint fill:#EFFBF5,stroke:#B9E9D2,color:#1F8A5F
    classDef sky fill:#EEF7FF,stroke:#BEDDF5,color:#2F75B0
    class A,F pink
    class B,E lav
    class C mint
    class D sky
```

<p align="center">
  <img src="docs/images/06_overview.png" alt="Station overview" width="85%">
</p>

| Half-way through the layup | Finished glass to the stringer |
|:--:|:--:|
| <img src="docs/images/02_half_layup.png" alt="Half layup" width="100%"> | <img src="docs/images/05a_module_on_outfeed.png" alt="Finished module" width="100%"> |

| Area | Implementation |
|:--|:--|
| Safety | Laser area scanners, hazard tape, E-stops, stack light (collaborative, no fence) |
| Signage | ISO 7010-style signs, floor markings, station board |
| CAD | 40 × 40 mm aluminium T-slot frames and machine housings (`tools/make_cad_and_signs.py`) |
| Monitoring | Contact check on every robot link for the whole run |

## Reproduce

**Requirements:** MATLAB R2026b with the free *MinGW-w64 Compiler* add-on · Webots R2025a · Windows.

```bash
git clone https://github.com/Minghui2003/-UR5e-simulation.git UR5e
```

**1. Verify the kinematics in MATLAB** (about 2 minutes, no Webots needed)

```matlab
cd tests; run_all_checks          % every line must say PASS
cd ../matlab
main_01_fk_verification           % D-H, FK at HOME, D-H vs Webots model
main_02_ik_waypoints              % IK for every waypoint of every cell
main_03_trajectory                % trajectories and predicted cycle time
```

**2. Run the simulation:** double-click `run_simulation.bat`, or open `webots/worlds/solar_cell_layup.wbt` in Webots
and press Run. Results are written to `webots/controllers/layup_matlab/results/results.txt`.

**3. Choose an experiment:** write `E1_baseline`, `E2_medium`, `E2_fast` or `E3_twist30` on the first line of
`webots/controllers/layup_matlab/experiment.txt`, then reload the world.

<details>
<summary><b>Troubleshooting</b></summary>

| Problem | Fix |
|:--|:--|
| `Supported compiler not detected` | Install the MinGW-w64 add-on in the MATLAB version that Webots starts; check with `mex -setup C`. |
| `Port 1234 is already in use` | Close every Webots window, then open one. |
| `Could not find file protofile_matlab_....h` after Reset | Close Webots, run `Remove-Item "$env:TEMP\protofile_matlab_*"` in PowerShell, reopen the world. |
| Screenshots are black | Keep the Webots window visible while it runs. |
| `Calibration ... FAIL` in results.txt | Regenerate the world with `build_world` in MATLAB. |

</details>

<details>
<summary><b>Repository structure</b></summary>

```
calculations/
  1_pre_simulation/       D-H, FK, IK, waypoints, predicted cycle time
  2_post_simulation/      one folder per experiment: results, screenshots, analysis.md
matlab/
  ur5e_params.m           every number: D-H, layout, speeds, experiments
  ur5e_fk.m  ur5e_ik.m    forward and inverse kinematics
  plan_cycle.m            motion planner shared by MATLAB and Webots
  predict_layup.m         cycle-time model (robot + conveyor)
  main_01 ... main_04     verification, waypoints, trajectory, results analysis
  build_world.m           generates the Webots world
webots/
  worlds/                 the workcell (generated)
  controllers/layup_matlab/   MATLAB controller: robot, conveyor PLC, logging
docs/                     station table, README images
tests/                    offline checks
run_simulation.bat        one-click start
```

</details>

<details>
<summary><b>Technical notes</b></summary>

| Topic | Detail |
|:--|:--|
| IK branch | Shoulder +1, elbow up, q5 = −90°; the pad always points down, so the arm never nears the wrist singularity |
| D-H vs Webots | Webots rounds link lengths to 1 mm; the controller uses these as-built values (pad match 0.0004 mm), hand work uses the official table (difference ≤ 0.1°) |
| Base frame | D-H base is turned 180° from the Webots UR5e frame; the world rotates the robot to match, and the controller calibrates this at HOME |
| Motion | Quintic profiles: zero speed and acceleration at every start and stop, so cells touch down at zero speed |
| Conveyor | PLC logic inside the same MATLAB controller; belt 0.35 m/s, photo-eye stop, next cell fed when the robot lifts |
| Gripper | Vacuum modelled as an attachment (manual's simplification) |
| Limitations | Simulated accuracy exceeds a real line (UR5e repeatability ±0.03 mm, plus vision and handling errors) |
| Changes from manual | MATLAB controller instead of Python; 2 × 3 grid instead of 2 × 6; medium speed as default |

</details>

---

<sub>KKMM4843 Manufacturing Automation · Group 9 · Universiti Kebangsaan Malaysia. Webots models keep their original licences (Cyberbotics, Apache 2.0, CC BY-NC 4.0).</sub>
