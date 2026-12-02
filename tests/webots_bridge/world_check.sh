#!/usr/bin/env bash
# Test-only: open the world in headless Webots, take two pictures, and print every warning or
# error Webots reports (environment noise of the container filtered out). Exit 1 if any.
# usage: world_check.sh OUT_DIR
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"; REPO="$(cd "$HERE/../.." && pwd)"
OUT="$(mkdir -p "$1" && cd "$1" && pwd)"
T="$REPO/webots/worlds/_bridge_test_check.wbt"
sed 's/controller "layup_matlab"/controller "<extern>"/' "$REPO/webots/worlds/solar_cell_layup.wbt" > "$T"
export USER=${USER:-tester}
xvfb-run -a -s "-screen 0 1600x1000x24" "$WEBOTS_HOME/webots" --batch --mode=fast --stdout --stderr "$T" > "$OUT/webots_console.log" 2>&1 &
sleep 15
cat > "$OUT/shots.m" <<OCT
for k=1:5, wb_robot_step(16); end
wb_supervisor_export_image('$OUT/view_main.png', 90); wb_robot_step(16);
v = wb_supervisor_node_get_from_def('VIEW'); pf = wb_supervisor_node_get_field(v,'position'); of = wb_supervisor_node_get_field(v,'orientation');
wb_supervisor_field_set_sf_vec3f(pf, [-1.3 -3.7 1.5]); wb_supervisor_field_set_sf_rotation(of, [-0.17 0.15 0.97 1.33]);
for k=1:3, wb_robot_step(16); end
wb_supervisor_export_image('$OUT/view_operator.png', 90); wb_robot_step(16);
wb_supervisor_simulation_quit(0);
OCT
WBRPC_CMD="'$WEBOTS_HOME/webots-controller' --robot-name=UR5e '$HERE/bridge.py' 2>/dev/null" timeout 300 \
  octave-cli -q --eval "addpath('$HERE'); cd('$OUT'); shots" > /dev/null 2>&1
sleep 2; pkill -f "webots-bin.*_bridge_test_check" 2>/dev/null; rm -f "$T"
grep -E "WARNING|ERROR" "$OUT/webots_console.log" | grep -viE "mesa|minimal requirements|as root|sound engine|USER or USERNAME|extern controller" > "$OUT/problems.txt"
echo "problems reported by Webots: $(wc -l < "$OUT/problems.txt")"; head -20 "$OUT/problems.txt"
[ ! -s "$OUT/problems.txt" ]
