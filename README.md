# 6-DOF UR5e Robot Simulation for Solar Cell Layup in a PV Module Assembly Line

KKMM4843 Manufacturing Automation, Group 1 (UKM). A Universal Robots **UR5e** cobot lays
12 half-cut solar cells (182 x 91 mm) from an infeed conveyor onto the module glass in a
2 x 6 grid with 2 mm gaps, turning every cell 90 deg. The station runs in **Webots R2025a**
and is controlled by **MATLAB** using our own D-H forward and inverse kinematics, so the maths
in the report is the code that drives the robot.

![Final layup](results/cloud_test/03_final_layup.png)

## What is in this repository

```
matlab/                     kinematics, planning, analysis (MATLAB R2026b, also runs in GNU Octave)
  ur5e_params.m             THE station table: every number (D-H, layout, speeds, experiments)
  dh_A.m  ur5e_fk.m         one D-H link matrix; forward kinematics (base -> suction pad)
  ur5e_ik.m                 general analytical IK, all 8 solutions
  ur5e_ik_down.m            simplified IK when the pad points straight down (used to run)
  webots_proto_fk.m         FK built from the Webots UR5e PROTO file itself (to verify D-H)
  layup_waypoints.m  place_positions.m  tcp_down.m   the 6 poses of a cycle, the 12 targets
  plan_cycle.m  seg_eval.m  quintic_s.m              motion plan shared by MATLAB and Webots
  predict_layup.m           cycle-time model (robot + conveyor)
  main_01_fk_verification.m D-H table, FK checks, D-H vs Webots PROTO, base-yaw offset
  check_kinematics.m        FK -> IK -> FK round trips (1000 random poses + layup poses)
  main_02_ik_waypoints.m    IK for all 12 cells, the 8 IK branches, waypoint CSV
  main_03_trajectory.m      quintic trajectory, speed check, predicted cycle time
  main_04_results.m         analyses a Webots results.csv
  build_world.m             writes the Webots world from ur5e_params.m
  export_station_table.m    writes docs/station_table.md from ur5e_params.m
webots/
  worlds/solar_cell_layup.wbt                the workcell (generated, do not edit by hand)
  assets/                                    local copy of every Webots model/texture used:
                                             the world opens with NO internet connection
  controllers/layup_matlab/layup_matlab.m    the MATLAB controller Webots starts
  controllers/layup_matlab/run_layup.m       robot program + conveyor "PLC" + logging
  controllers/layup_matlab/experiment.txt    which experiment the next run uses
  controllers/layup_matlab/results/          written by each run (results.txt, .csv, screenshots)
docs/station_table.md       station table for the report (generated)
docs/LOCAL_CLAUDE_CODE_PROMPT.md   prompt for Claude Code on your laptop
results/cloud_test/         results of the automated test runs (see "Results" below)
tools/vendor_webots_assets.py   re-creates webots/assets (only if you add new Webots models)
tests/run_all_checks.m      offline checks (no Webots needed)
tests/webots_bridge/        test-only bridge used in the cloud (Octave + Linux Webots)
```

## 1. Install (Windows, once)

1. **MATLAB R2026b** (UKM licence). No toolbox is required. If the Robotics System Toolbox is
   installed, `main_01` also compares with MathWorks' own `loadrobot('universalUR5e')`.
   **Required on every new PC: the free MinGW-w64 compiler add-on.** Webots connects to MATLAB
   through a C library that MATLAB must compile once. In MATLAB: Home, Add-Ons, Get Add-Ons,
   search "MinGW", install "MATLAB Support for MinGW-w64 C/C++/Fortran Compiler". Check with
   `mex -setup C` (it must name MinGW64). Without it Webots shows
   `Error using loadlibrary: Supported compiler not detected` and the robot does not move.
   **Several MATLAB versions on one PC?** Webots starts the one named in Webots, Tools,
   Preferences, General, "MATLAB command" (if empty, usually the newest). The add-on is per
   version: install it in that version, or set "MATLAB command" to the version that has it,
   e.g. `C:\Program Files\MATLAB\R2026a\bin\matlab.exe`. The Webots console line
   `Starting controller: "...\R20xxx\bin\matlab.exe"` shows which one it uses.
   **Then test the link:** in MATLAB, `cd tools; check_webots_matlab`. It selects MinGW if it is
   installed but not selected, clears stale files and runs Webots' own launcher test; it must end
   with `PASS`.
2. **Webots R2025a** from cyberbotics.com. Webots finds MATLAB on its own when a controller is a
   `.m` file. (If it does not: Webots, Tools, Preferences, General, "MATLAB command" = the full path
   of `matlab.exe`.)
3. Get this repository (branch `claude/cool-mayer-e8qr1z`) into
   `C:\Users\irfan\OneDrive\Document\MATLAB\UR5e`.

## 2. Check the maths in MATLAB (2 minutes)

In MATLAB's Current Folder go to the repository, then:

```matlab
cd tests; run_all_checks      % every line must say PASS
cd ../matlab
main_01_fk_verification       % D-H tables, FK at HOME = (-0.4919, -0.1333, 0.3879) m, base yaw
check_kinematics              % FK -> IK -> FK round trips
main_02_ik_waypoints          % Table 5.5 of the manual, all 12 cells, the 8 IK branches figure
main_03_trajectory            % trajectory figures, predicted cycle time 13.0 s / 7.4 s / 7.0 s
```

Figures and CSV files go to `matlab/out/`.

## 3. Run the simulation

1. Close any other Webots window first (two Webots at once give "port 1234 is already in use").
   Webots: **File, Open World**, choose `webots/worlds/solar_cell_layup.wbt`. Every model and
   texture is in `webots/assets`, so nothing is downloaded and no internet is needed.
2. Press **Run**. Webots starts MATLAB by itself and runs `layup_matlab.m`. Keep the Webots window
   visible: the screenshots are taken from the 3D view.
3. Watch: MATLAB needs 10-30 s to start; then the arm goes HOME, calibrates itself, then a cell slides out of the cassette along the
   belt, breaks the red photo-eye beam and stops. The robot picks it from the top, turns it on the
   way and sets it down gently on the glass. The stack light is green while working, amber while
   waiting for a cell, red on a fault.
4. Read `webots/controllers/layup_matlab/results/results.txt`: one line per cell plus a summary,
   and any error with its line number (easier than the Webots console).
5. In MATLAB run `main_04_results` for statistics and `out/fig_results.png`.

### Experiments (manual 9.1)

Put one name on the first line of `webots/controllers/layup_matlab/experiment.txt`, save,
**reload the world**, press Run. Copy the `results` folder after each run (for example to
`results/E2_fast/`) because the next run overwrites it.

| Name | What changes |
|---|---|
| `E1_baseline` | nothing: 1.5 rad/s joints, 0.10 m/s straight moves, twist +-10 deg |
| `E2_medium` / `E2_fast` | 2.5 rad/s + 0.20 m/s / 3.0 rad/s + 0.25 m/s |
| `E3_twist0` / `E3_twist20` / `E3_twist30` | incoming twist 0 / +-20 / +-30 deg |
| `E4a_gap3` | 3 mm gap between cells |
| `E4b_glassX50` | the glass table moved 50 mm in +x (the controller moves it in the world) |

## 4. How it works (plain words)

**The robot model (D-H).** Each of the 6 joints is described by 4 numbers (theta, d, a, alpha).
Multiplying the 6 link matrices gives where the suction pad is: forward kinematics (FK).
Going the other way, from "pad here, turned this much" to 6 joint angles, is inverse kinematics
(IK). The UR5e has up to 8 IK answers; because our pad always points straight down, we use one
fixed branch (shoulder +1, elbow up, wrist 2 at -90 deg), which can never hit the wrist
singularity.

**Checking the model against Webots (step 2 of the plan).** `webots_proto_fk.m` rebuilds the arm
from the joint positions and axes written in the Webots `UR5e.proto` file and compares it with the
D-H model (`main_01`). Findings:

- **Base-yaw offset: 180 deg.** The UR D-H base frame is turned 180 deg about the vertical axis from
  the Webots UR5e frame. The world turns the robot node by 180 deg, so the D-H base frame equals
  the world frame and every coordinate in the station table can be used directly.
- **Tool axis:** the Webots `toolSlot` points along its **+y** axis (D-H flange = toolSlot x Rx(+90 deg)).
- **Webots rounds the link lengths to 1 mm** (d1 0.163, d4 0.134, d5 = d6 0.100, a3 -0.392). With
  the official UR table the pad is up to 1.5 mm off in Webots; with these "as-built" numbers it
  matches to 0.0004 mm. The report and hand calculations use the official table; the controller
  uses the as-built one (`ur5e_params('webots')`), like a real robot's factory calibration.
- At run time the controller **calibrates itself at HOME**: it compares FK with the pad position
  measured by the simulator for base yaw 0 and 180 deg and keeps the better one (must be < 2 mm).

**The cycle.** For each cell: pre-pick 100 mm above, straight down, vacuum on (0.3 s), straight up
150 mm, swing to 100 mm above the target while turning the cell by 90 deg minus its twist,
straight down at 0.10 m/s, vacuum off, straight up. Joint moves and straight moves both use a
quintic (5th-order) profile, so speed and acceleration are zero at the start and the end and
the cell touches the glass at zero speed. MATLAB (`main_03`) and Webots run the **same** planner
(`plan_cycle.m`), so predicted and measured times can be compared.

**The conveyor "PLC".** The feeder logic runs inside the same MATLAB controller (one MATLAB, not
two). It moves the cell along the belt at 0.15 m/s; when the cell's front edge reaches the
photo-eye beam it stops the belt and signals READY. The robot signals PICKED when it lifts the
cell, and the PLC immediately feeds the next one while the robot places, so the conveyor
rarely makes the robot wait.

**The vacuum gripper.** Modelled by attaching the cell to the pad while the vacuum is on (the
manual's simplification, state it in the report). The cell follows the pad position measured in
the simulation, so placement errors include the real tracking error of the simulated motors.

**What is logged** (`results/`): `results.txt` (readable log, calibration, every cell, summary,
collisions, errors); `results.csv` (per cell: twist, cycle time, waiting time, position and angle error,
FK vs measured pad, measured and planned joint angles at the place pose); `joint_log.csv`
(every 5th step: commanded and measured joints, FK and measured pad position); screenshots
`01_start.png`, `02_half_layup.png`, `03_final_layup.png`, `04_glass_top_view.png`.

## 5. The workcell (as in a real factory)

The cell stands inside a **360 degree factory hall** (Webots' "factory" cube map, whose HDR
images also light the materials, so metal and glass reflect the hall). Materials are Webots'
textured PBR appearances: brushed aluminium profiles, brushed steel, galvanised feet, rubber belt,
glossy painted machines, a chequer-plate robot base, real **solar cell texture** on every cell,
an epoxy-coated floor and clear module glass with printed layout lines.

Cobots usually work **without a fence**, so the cell is guarded the way a real UR application is:

- two **safety laser area scanners** at opposite corners (set `showFields = true` in
  `build_world.m` to draw their protective and warning fields on the floor for a slide);
- **yellow/black hazard tape** around the robot's working zone, green walkways, a yellow forklift
  aisle line;
- a **stack light** on the control cabinet (green running, amber waiting, red fault), the UR control
  box and teach pendant, an **operator HMI** with a real E-stop button, a local E-stop on the
  conveyor, and an **operator** standing outside the zone at the HMI;
- the line around the station: **cell tester and sorter** upstream, the cell **cassette** feeding the
  infeed conveyor with its **photo-eye** and reflector, the **layup table** with locating pins, the
  **outfeed roller conveyor** and the **stringer** downstream;
- factory life: a parked **forklift**, **pallet stacks**, blue cassette **crates**, a **glass-sheet cart**,
  a **fire extinguisher** with floor marking, high-bay lamps, and the robot cable in a yellow floor
  cable protector.

No object has a camera (cameras draw black overlay boxes). All models come from Webots R2025a
and keep their licences (Cyberbotics "use with Webots", Apache 2.0, FireExtinguisher CC BY-NC 4.0).

**Collisions.** The robot's self-collision is on, and the controller **watches for contacts all the
time** (contact points on the robot or any of its parts, except its base standing on the
pedestal) and reports them in results.txt; a clean run says `0 sample(s) with contact`. A
finding from testing: in its all-zero start pose (before the controller takes over) the
stretched arm reaches 0.85 m, and the tester machine first stood within that reach; the wrist
touched it and the arm twitched at start-up. The machine now stands outside the reach.
Every object near the robot must stay more than about 1.05 m from the base axis or below the
belt height.

## 6. Results

Automated test runs, made in the cloud with the same controller code (in GNU Octave through a
test bridge) and a real Webots R2025a on Linux, are in `results/cloud_test/`.
See `results/cloud_test/SUMMARY.md`. Run it on your laptop with MATLAB to get your own numbers.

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

Main points: no collision in any run; E2_medium meets the 8 s target (7.55 s per cell); at E2_fast the conveyor, not the robot, limits the rate; every run placed 12/12 cells within 0.012 mm and 0.0 deg; Webots joint angles match the MATLAB plan within 0.11 deg; predicted vs measured cycle 12.99 s vs 13.07 s.

## 7. Changing a number

Edit `matlab/ur5e_params.m`, then in MATLAB:

```matlab
cd matlab; export_station_table; build_world
```

and reload the world in Webots. Never edit the `.wbt` file by hand. If you must, do not save it
with PowerShell `Set-Content -Encoding utf8`: that adds a BOM, which breaks `.wbt` files.

## 8. Troubleshooting

| Problem | Fix |
|---|---|
| `Error using loadlibrary: Supported compiler not detected` | The MATLAB that **Webots** starts (see `Starting controller: "...\R20xxx\..."` in the console) has no compiler. Install the MinGW-w64 add-on in that version, or point Webots (Tools, Preferences, General, MATLAB command) to the version that has it. Then `cd tools; check_webots_matlab` in that version. |
| `Port 1234 is already in use` | Another Webots is running. Close all Webots windows (PowerShell: `Stop-Process -Name webots-bin, webotsw`), open one. |
| `Waiting ... webots_matlab_lock` | A previous MATLAB start was interrupted; it is deleted after 5 s automatically. |
| A model or texture "Unable to find resource" | `webots/assets` is incomplete: pull the repository again, or run `python tools/vendor_webots_assets.py` (needs internet once). |
| MATLAB does not start / "Could not find file protofile_..." | The controller deletes the cached `protofile_matlab_*` in `tempdir` at every start. If Webots was reinstalled, re-apply the `str2func(protofile)` patch to Webots' `lib/controller/matlab/launcher.m`. |
| results.txt says `Calibration ... FAIL` | The robot is not the UR5e, or `PAD_TCP` was moved out of the toolSlot. Regenerate the world with `build_world`. |
| Screenshots are black | Keep the Webots window visible and not minimised while it runs (Fast mode without rendering cannot take pictures). |
| Robot moves slowly | Use the fast-forward button; turn off shadows (View menu). |
| Need to stop | Stop the simulation or close the Webots that was started. Do not force-close every MATLAB process. |

## 9. Tests

- `tests/run_all_checks.m` (MATLAB or Octave): kinematics, IK branches, trajectories, that the
  committed world equals `build_world()` and has no BOM, and that every experiment is reachable.
- `tests/webots_bridge/` (Linux, test only): runs the real controller code in GNU Octave against a
  real headless Webots via a small Python bridge (`run_bridge_test.sh`, `run_all_experiments.sh`).

## Differences from the project manual

- The controller is **MATLAB** (the manual's starter code used Python). Kinematics, planning and
  analysis are one code base, so "MATLAB derives, Webots executes, MATLAB compares" is literal.
- The conveyor PLC runs inside the robot controller (one MATLAB process instead of two).
- The controller uses the **as-built** D-H numbers of the Webots model (see section 4) and
  calibrates the base yaw automatically.
- The world sets `CFM 1e-7`: with Webots' default the arm sagged 0.35 mm under gravity.
