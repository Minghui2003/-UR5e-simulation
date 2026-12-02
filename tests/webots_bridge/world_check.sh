#!/usr/bin/env bash
# Test-only: open the world in headless Webots, take pictures from several viewpoints, and print
# every warning or error Webots reports (container noise filtered out). Exit 1 if any.
# usage: world_check.sh OUT_DIR
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"; REPO="$(cd "$HERE/../.." && pwd)"
OUT="$(mkdir -p "$1" && cd "$1" && pwd)"
T="$REPO/webots/worlds/_bridge_test_check.wbt"
sed 's/controller "layup_matlab"/controller "<extern>"/' "$REPO/webots/worlds/solar_cell_layup.wbt" > "$T"
export USER=${USER:-tester}
xvfb-run -a -s "-screen 0 1600x1000x24" "$WEBOTS_HOME/webots" --batch --mode=fast --stdout --stderr "$T" > "$OUT/webots_console.log" 2>&1 &
sleep 15
cat > "$OUT/shots.m" <<'OCT'
out = getenv('SHOT_DIR');
v = wb_supervisor_node_get_from_def('VIEW'); pf = wb_supervisor_node_get_field(v, 'position'); of = wb_supervisor_node_get_field(v, 'orientation');
views = {'view_main', [], []; 'view_walkway', [0.9 -3.7 1.05], [0.2 -0.3 -0.25]; ...
         'view_overview', [4.2 -4.2 3.6], [0.3 0.4 -0.6]; 'view_tester', [-0.2 -1.0 0.5], [-1.3 -0.45 -0.05]};
for k = 1:5, wb_robot_step(16); end
for i = 1:size(views, 1)
  if ~isempty(views{i, 2})
    p = views{i, 2}; t = views{i, 3}; f = (t - p) / norm(t - p); l = cross([0 0 1], f); l = l / norm(l); u = cross(f, l);
    wb_supervisor_field_set_sf_vec3f(pf, p); wb_supervisor_field_set_sf_rotation(of, rotm_to_axang([f' l' u']));
  end
  for k = 1:3, wb_robot_step(16); end
  wb_supervisor_export_image(fullfile(out, [views{i, 1} '.png']), 90); wb_robot_step(16);
end
wb_supervisor_simulation_quit(0);
OCT
SHOT_DIR="$OUT" WBRPC_CMD="'$WEBOTS_HOME/webots-controller' --robot-name=UR5e '$HERE/bridge.py' 2>/dev/null" timeout 300 \
  octave-cli -q --eval "addpath('$HERE'); addpath('$REPO/matlab'); cd('$OUT'); shots" > "$OUT/octave.log" 2>&1
sleep 2; pkill -f "webots-bin.*_bridge_test_check" 2>/dev/null; rm -f "$T"
grep -E "WARNING|ERROR" "$OUT/webots_console.log" | grep -viE "mesa|minimal requirements|as root|sound engine|USER or USERNAME|extern controller" > "$OUT/problems.txt"
echo "problems reported by Webots: $(wc -l < "$OUT/problems.txt")"; head -20 "$OUT/problems.txt"
[ ! -s "$OUT/problems.txt" ]
