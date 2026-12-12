---
name: report-summary
description: Update calculations/SUMMARY_report_results_discussion.md, the short Results and Discussion text for the 10-page report (formulas, one worked example per method, rest from MATLAB/Webots). Use when the student asks for report text, results, discussion, or to shorten the report.
---
# Report summary (Results and Discussion, page-limited)

Goal: about 2 report pages. The full working lives in the team summary, not here.

1. Read `calculations/SUMMARY_report_results_discussion.md`, `calculations/2_post_simulation/summary.md` and, if
   needed, `calculations/SUMMARY_team_step_by_step.md`.
2. Structure: Kinematic results (FK, IK, cycle-time prediction) -> Simulation results (one table) -> Discussion
   (speed, precision, flexibility, prediction vs simulation, limitations).
3. Formulas: numbered equations, each method shown ONCE with ONE short worked example. Everything else is stated as
   computed in MATLAB (`main_01`..`main_04`, `predict_layup`) or measured in Webots, with a pointer to a table.
4. Use only numbers that appear in `summary.md`, the `analysis.md` files or the team summary. Never invent numbers or
   references. Keep Table and Equation numbers as placeholders (X, Y, Z) for the student to renumber.
5. Formal, concise academic English (UK spelling). Keep under ~1100 words; if asked to shorten, cut discussion
   wording before cutting numbers, targets or limitations.
6. Do not change code or results files. Commit as `docs: update report summary`.
