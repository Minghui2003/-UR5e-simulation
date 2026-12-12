---
name: team-summary
description: Update calculations/SUMMARY_team_step_by_step.md, the full step-by-step hand-calculation summary for group members. Use when the student asks for the team summary, to explain the calculations to group mates, or after a new experiment is added.
---
# Team summary (full working, for group members)

Goal: a group member with a calculator can follow and redo every number.

1. Read `calculations/SUMMARY_team_step_by_step.md` (current version), `calculations/1_pre_simulation/*`,
   `calculations/2_post_simulation/summary.md` and each `<experiment>/results.csv`.
2. Keep the 9-part structure: station numbers, D-H, FK, IK, safety checks, cycle time before the run,
   results after the run, predicted vs measured, words to know.
3. Every number must show its working (formula -> substituted values -> result). Degrees, 4 decimals in between,
   angles wrapped to -180..+180, atan2 not tan^-1.
4. New experiment: add its row to parts 6-8, computed from its `results.csv` with
   cycle(n) = t_place(n) - t_place(n-1), mean over cells 2-6, throughput = 60 / mean, e_pos = sqrt(dx^2 + dy^2).
5. Check every value against the CSV files and the manual (Table 5.8, Appendix C.6). Report any difference instead
   of silently changing it.
6. Simple English. Do not change any code or results files. Commit as `docs: update team summary`.
