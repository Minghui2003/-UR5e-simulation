#!/usr/bin/env bash
# Media-only: run the real layup (controller code in Octave via the bridge) in headless Webots
# while a FILM_CREW camera robot (film_crew.py) records frames and stills from a shot plan.
# usage: film_run.sh PLAN.json OUT_DIR [EXPERIMENT]      (needs WEBOTS_HOME, xvfb-run, octave-cli)
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"; REPO="$(cd "$HERE/../.." && pwd)"
PLAN="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
OUT="$(mkdir -p "$2" && cd "$2" && pwd)"; EXP="${3:-E2_medium}"
mkdir -p "$OUT/frames" "$OUT/stills"
T="$REPO/webots/worlds/_bridge_test_film_$$.wbt"
sed 's/controller "layup_matlab"/controller "<extern>"/' "$REPO/webots/worlds/solar_cell_layup.wbt" > "$T"
cat >> "$T" <<'NODE'
DEF FILM_CREW Robot {
  translation 3 -3 1.5
  name "FILM_CREW"
  controller "<extern>"
  supervisor TRUE
  children [
    Camera { name "video" width 1280 height 720 fieldOfView 0.75 near 0.02 antiAliasing TRUE }
    Camera { name "still" width 2560 height 1440 fieldOfView 0.75 near 0.02 antiAliasing TRUE }
  ]
}
NODE
export USER=${USER:-tester}
xvfb-run -a -s "-screen 0 1600x1000x24" "$WEBOTS_HOME/webots" --batch --mode=fast --no-rendering --stdout --stderr "$T" > "$OUT/webots_console.log" 2>&1 &
sleep 15
"$WEBOTS_HOME/webots-controller" --robot-name=FILM_CREW "$HERE/film_crew.py" "$PLAN" > "$OUT/film.log" 2>&1 &
FILM=$!
export WBRPC_CMD="'$WEBOTS_HOME/webots-controller' --robot-name=UR5e '$HERE/bridge.py' 2>'$OUT/bridge.log'"
export LAYUP_EXPERIMENT="$EXP" LAYUP_QUIT_WHEN_DONE=1
octave-cli -q --eval "addpath('$HERE'); addpath('$REPO/matlab'); addpath('$REPO/webots/controllers/layup_matlab'); try, run_layup('$OUT'); catch e, lay_log('$OUT', 'ERROR: %s', lay_err_text(e)); end" > "$OUT/octave.log" 2>&1
sleep 2; kill $FILM 2>/dev/null; pkill -f "webots-bin.*_bridge_test_film_$$" 2>/dev/null
rm -f "$T" "$REPO/webots/worlds/._bridge_test_film_$$.wbproj"
echo "frames: $(ls "$OUT/frames" | wc -l)  stills: $(ls "$OUT/stills" | wc -l)"
