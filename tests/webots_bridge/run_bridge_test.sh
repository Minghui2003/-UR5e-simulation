#!/usr/bin/env bash
# Test-only: run the real controller code (Octave) against a real headless Webots (Linux).
# usage: run_bridge_test.sh OUT_DIR [EXPERIMENT] [render]
#   OUT_DIR    where results/ (results.txt, results.csv, joint_log.csv, screenshots) go
#   EXPERIMENT one of the names in ur5e_params.m (default E1_baseline)
#   render     pass "render" to render the 3D view (needed for screenshots, slower)
# Needs: WEBOTS_HOME, xvfb-run, octave-cli, python3.
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"
OUT="$(mkdir -p "$1" && cd "$1" && pwd)"
EXP="${2:-E1_baseline}"
RENDER="${3:-}"
WORK="$(mktemp -d)"
mkdir -p "$WORK/worlds"
sed 's/controller "layup_matlab"/controller "<extern>"/' "$REPO/webots/worlds/solar_cell_layup.wbt" > "$WORK/worlds/test.wbt"
FLAGS="--batch --mode=fast --stdout --stderr"
[ "$RENDER" = "render" ] || FLAGS="$FLAGS --no-rendering"
export USER=${USER:-tester}
xvfb-run -a -s "-screen 0 1600x1000x24" "$WEBOTS_HOME/webots" $FLAGS "$WORK/worlds/test.wbt" > "$OUT/webots_console.log" 2>&1 &
WB=$!
sleep 8
export WBRPC_CMD="'$WEBOTS_HOME/webots-controller' --robot-name=UR5e '$HERE/bridge.py' 2>'$OUT/bridge.log'"
export LAYUP_EXPERIMENT="$EXP" LAYUP_QUIT_WHEN_DONE=1
octave-cli -q --eval "addpath('$HERE'); addpath('$REPO/matlab'); addpath('$REPO/webots/controllers/layup_matlab'); try, run_layup('$OUT'); catch e, lay_log('$OUT', 'ERROR: %s', lay_err_text(e)); exit(1); end" 2>&1 | tail -5
STATUS=${PIPESTATUS[0]}
sleep 2; kill $WB 2>/dev/null; pkill -f "webots-bin.*$WORK" 2>/dev/null
rm -rf "$WORK"
exit $STATUS
