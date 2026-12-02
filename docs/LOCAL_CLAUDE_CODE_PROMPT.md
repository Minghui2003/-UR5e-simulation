# Prompt for a local Claude Code session (on your Windows laptop)

The cloud session that built this project has no MATLAB and no Windows Webots. It tested
everything in GNU Octave and in a headless Linux Webots R2025a instead. To run and fix things
on your own laptop, open **Claude Code** in the repository folder
(`C:\Users\irfan\OneDrive\Document\MATLAB\UR5e`) and paste the prompt below.

Optional but useful: add the MathWorks MATLAB MCP server so Claude can run MATLAB itself
(github.com/matlab/matlab-mcp-core-server, follow its README for the `claude mcp add` line).

---

```text
This repo is a UR5e solar cell layup simulation: Webots R2025a world + MATLAB R2026b controller.
Read README.md first, then docs/station_table.md. I am new to robotics: explain simply.

Goal: get the simulation running reliably on this Windows laptop, then collect results.

1. In MATLAB, from the repo: cd tests; run_all_checks  -> every line must say PASS.
2. Open webots/worlds/solar_cell_layup.wbt in Webots R2025a and press Run. Webots starts MATLAB
   by itself (do not start the controller by hand).
3. After the run, read webots/controllers/layup_matlab/results/results.txt (the Webots console is
   hard to read; the controller writes every line and any error there). Expected for the default
   E2_medium: 6 cells, mean cycle about 7.5 s, position error well under 0.5 mm, "Calibration at HOME ...
   PASS", "Collisions ... 0 sample(s) ... PASS". Compare with results/cloud_test/SUMMARY.md
   (same seed, so the twists are identical).
4. If something fails, fix it, re-run, and repeat until it is reliable. Then run every experiment
   (change the first line of webots/controllers/layup_matlab/experiment.txt, reload the world, Run),
   copy each results folder to results/<experiment>/, and run matlab/main_04_results.m on each.

Things already learned (follow them):
- MATLAB needs the free "MATLAB Support for MinGW-w64 C/C++/Fortran Compiler" add-on, otherwise
  Webots shows "loadlibrary: Supported compiler not detected". It is per MATLAB VERSION: this PC
  has R2026a and R2026b; Webots starts the one in Tools > Preferences > General > MATLAB command
  (console line "Starting controller: ...\R20xxx\bin\matlab.exe"). Check: tools/check_webots_matlab.m
- Only one Webots at a time ("port 1234 is already in use" means another is open).
- Every PROTO/mesh/texture is in webots/assets and the world refers to them by relative path:
  no internet needed. This install has no local PROTO files, so webots:// URLs would fail;
  never add one. New Webots models: add them to tools/vendor_webots_assets.py and run it.
- Webots finds MATLAB on its own. The controller deletes the cached protofile_matlab_* in tempdir
  at every start, so Webots' launcher.m always rebuilds it (that is why MinGW is needed) and the
  old str2func(protofile) patch of launcher.m is not required.
- Screenshots come from wb_supervisor_export_image: keep the Webots window visible while it runs.
- Heavy parts need stiff contacts (ContactProperties softCFM 1e-6); the world also sets
  WorldInfo CFM 1e-7 so the arm does not sag (measured 0.35 mm sag with the default).
- In the all-zero start pose the stretched arm reaches about 0.85 m (plus the gripper): keep
  objects at robot-base height more than ~1.05 m from the base axis, or the arm twitches at
  start-up. results.txt reports every collision of the robot (selfCollision is TRUE).
- In PROTO templates the markers are %< >% and %<= >%; never put a // comment on the same line
  as >%.
- Avoid robots with cameras (e.g. MiR100): they draw black overlay boxes.
- PowerShell Set-Content -Encoding utf8 adds a BOM, which breaks .wbt files. Do not edit the
  .wbt by hand at all: change matlab/ur5e_params.m or matlab/build_world.m and run build_world.
- Do not force-close every MATLAB process; close only the Webots that was started.

Ask me before pushing. Commit to the branch claude/cool-mayer-e8qr1z.
```
