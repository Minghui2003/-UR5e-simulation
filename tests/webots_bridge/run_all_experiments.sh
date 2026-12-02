#!/usr/bin/env bash
# Test-only: every experiment headless in real Webots, then a rendered E1 for screenshots.
# usage: run_all_experiments.sh OUT_DIR
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="$1"; mkdir -p "$OUT"
for E in ${EXPERIMENTS:-E1_baseline E2_medium E2_fast E3_twist0 E3_twist20 E3_twist30 E4a_gap3 E4b_glassX50}; do
  echo "=== $E $(date +%T)"
  "$HERE/run_bridge_test.sh" "$OUT/$E" "$E" || echo "FAILED $E"
  grep -E "DONE|Cycle time|Position error|Orientation error|FK vs|Joint angles|Collisions|ERROR|WARNING" "$OUT/$E/results/results.txt"
done
echo "=== E1_baseline rendered $(date +%T)"
"$HERE/run_bridge_test.sh" "$OUT/E1_baseline_rendered" E1_baseline render || echo "FAILED render"
echo "=== ALL DONE $(date +%T)"
