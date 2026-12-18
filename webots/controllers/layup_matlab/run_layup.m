function S = run_layup(ctrlDir)
%RUN_LAYUP  The layup station: feeder "PLC" + UR5e robot program, with logging.
%   Sequence per cell (manual 4.1 / 8.1):
%     PLC feeds a cell along the belt -> photo-eye beam broken -> belt stops, READY
%     robot reads the cell pose ("vision" = supervisor), plans 8 segments with plan_cycle.m:
%       pre-pick -> pick (straight down) -> vacuum ON -> lift -> pre-place (turning the cell
%       90 deg minus its twist) -> place (straight down, gentle) -> vacuum OFF -> retract
%     PICKED is sent when the lift starts, so the PLC feeds the next cell while the robot
%     places the current one.
%   Logged in results/: results.txt (readable log + errors), results.csv (one row per cell),
%   joint_log.csv (commanded vs measured joints, FK vs measured pad position), screenshots.
%   The suction pad is modelled by attaching the cell to the TCP (supervisor), a stated
%   simplification (manual 7.5).
P = ur5e_params('webots');
S.P = P; S.dir = ctrlDir; S.res = fullfile(ctrlDir, 'results');
if ~exist(S.res, 'dir'), mkdir(S.res); end
lay_log(ctrlDir, 'new');
lay_clean_proto(ctrlDir, 'start');                  % the next Reset/Reload must rebuild it
lay_log(ctrlDir, 'Experiment %s | D-H table %s | v_joint %.2f rad/s | v_linear %.2f m/s | twist +-%g deg | gap %.1f mm | glass (%.3f, %.3f)', ...
    P.experiment, P.dhSet, P.vJointMax, P.vLinear, P.yawErrDeg, P.gap * 1e3, P.glassXY);
S.dtMs = wb_robot_get_basic_time_step(); S.dt = S.dtMs / 1000;

%% devices
names = {'shoulder_pan_joint', 'shoulder_lift_joint', 'elbow_joint', 'wrist_1_joint', 'wrist_2_joint', 'wrist_3_joint'};
for i = 1:6
    S.m{i} = wb_robot_get_device(names{i});
    S.s{i} = wb_robot_get_device([names{i} '_sensor']);
    if lay_isnull(S.m{i}) || lay_isnull(S.s{i})
        error('layup:device', 'Device %s not found: is the robot a UR5e?', names{i});
    end
    wb_motor_set_velocity(S.m{i}, P.qMaxVel(i));
    wb_position_sensor_enable(S.s{i}, S.dtMs);
end

%% scene nodes
S.robot = need('UR5E');
S.pad = find_pad(S.robot);
N = P.nCells;
for n = 1:N
    node = need(sprintf('CELL%d', n));
    S.cellT{n} = wb_supervisor_node_get_field(node, 'translation');
    S.cellR{n} = wb_supervisor_node_get_field(node, 'rotation');
end
S.beam = [];
b = wb_supervisor_node_get_from_def('BEAM_APP');
if ~lay_isnull(b), S.beam = wb_supervisor_node_get_field(b, 'emissiveColor'); end
S.view = wb_supervisor_node_get_from_def('VIEW');
apply_layout(S);                                    % glass and cell outlines from ur5e_params

%% random incoming cells (same seed -> same run)
u = lcg_rand(P.seed, 2 * N);                        % identical in MATLAB and Octave
S.twist = (2 * u(1:N) - 1) * P.yawErrDeg * pi/180;
S.lat = (2 * u(N+1:2*N) - 1) * P.latErr;
S.C = place_positions(P);

%% state
S.t = 0; S.held = 0; S.rel = eye(4); S.qCmd = zeros(1, 6); S.q = zeros(1, 6);
S.plc = struct('state', 'IDLE', 'cell', 0, 'tReady', 0, 'beam', false);
S.padErrMax = 0; S.logStep = 0; S.contactsOn = true; S.nCollisions = 0; S.nStartContacts = 0; S.homed = false; S.lastCollisionLog = -inf;
S.jfid = fopen(fullfile(S.res, 'joint_log.csv'), 'w');
fprintf(S.jfid, 't,cell,q1c,q2c,q3c,q4c,q5c,q6c,q1,q2,q3,q4,q5,q6,fk_x,fk_y,fk_z,pad_x,pad_y,pad_z,fk_vs_meas_mm\n');
S.rows = zeros(0, 26);
S.Tw = base_frame(P.baseYaw, P.robotXYZ);           % refined by the calibration below
S = step(S);
S.q = read_q(S); S.qCmd = S.q;

%% go HOME, then base-yaw calibration (manual 7.6, done automatically)
% At start-up the arm is stretched out and still settling, so calibrate at HOME:
% which D-H base yaw (0 or 180 deg) puts FK where the supervisor measures the pad?
lay_lamps(ctrlDir, 'run');
S = move_joint(S, P.qHome, 'home');
for k = 1:15, S = hold_step(S); end
if ~isempty(S.pad)
    p = pad_pos(S);
    e0 = norm(tcp_world(S, base_frame(0, P.robotXYZ)) - p);
    e1 = norm(tcp_world(S, base_frame(pi, P.robotXYZ)) - p);
    if e0 <= e1, yaw = 0; else, yaw = pi; end
    S.Tw = base_frame(yaw, P.robotXYZ);
    lay_log(ctrlDir, 'Calibration at HOME: pad error with D-H base yaw 0 = %.3f mm, yaw 180 = %.3f mm -> using %g deg (%s, limit 2 mm)', ...
        e0 * 1e3, e1 * 1e3, yaw * 180/pi, pass_fail(min(e0, e1) < 0.002));
    if min(e0, e1) > 0.002
        lay_lamps(ctrlDir, 'fault');
        error('layup:calibration', 'D-H model does not match the Webots robot (best %.1f mm).', min(e0, e1) * 1e3);
    end
else
    lay_log(ctrlDir, 'Calibration: PAD_TCP node not reachable, using base yaw %g deg from ur5e_params', P.baseYaw * 180/pi);
end
S.padErrMax = 0;
S.homed = true;                                     % collision watch counts from here on

%% start the feeder
S = plc_feed(S, 1);
S = snap(S, '01_start.png');

%% the cells
tLastPlace = S.t; tStart = S.t;
for n = 1:N
    lay_lamps(ctrlDir, 'wait');
    tw0 = S.t;
    while ~(strcmp(S.plc.state, 'READY') && S.plc.cell == n)
        S = hold_step(S);
        if S.t - tw0 > 60, error('layup:feeder', 'Cell %d never reached the photo-eye.', n); end
    end
    wait = S.t - tw0;
    lay_lamps(ctrlDir, 'run');
    [xy, yaw] = cell_pose(S, n);                     % "vision": measured cell pose, D-H frame
    segs = plan_cycle(n, xy, yaw, S.qCmd, P);
    for k = 1:numel(segs)
        if strcmp(segs(k).label, 'lift'), S = plc_picked(S, n); end
        if strcmp(segs(k).vacuum, 'on')              % settle, vacuum on, dwell
            S = settle(S, segs(k).qB);
            S = grip(S, n);
            S = run_seg(S, segs(k));
        elseif strcmp(segs(k).vacuum, 'off')         % settle, vacuum off, dwell
            S = settle(S, segs(k).qB);
            qMeas = S.q; qPlan = segs(k).qB;
            [S, err] = release(S, n);
            cyc = S.t - tLastPlace; tLastPlace = S.t;
            S.rows(end+1, :) = [n S.C(n, 2:3) S.twist(n) * 180/pi S.lat(n) * 1e3 S.plc.tReady S.t cyc wait ...
                err.pos * 1e3 err.dx * 1e3 err.dy * 1e3 err.ang * 180/pi S.padErrMax * 1e3 qMeas * 180/pi qPlan * 180/pi];
            lay_log(ctrlDir, 'cell %2d -> row %d col %d | twist %+5.1f deg | cycle %6.2f s (waited %4.2f) | pos err %.3f mm | ang err %.3f deg | FK vs measured pad %.3f mm', ...
                n, S.C(n, 2), S.C(n, 3), S.twist(n) * 180/pi, cyc, wait, err.pos * 1e3, err.ang * 180/pi, S.padErrMax * 1e3);
            S.padErrMax = 0;
            S = run_seg(S, segs(k));
            if n == ceil(N / 2), S = snap(S, '02_half_layup.png'); end
        else
            S = run_seg(S, segs(k));
        end
    end
end
S = move_joint(S, P.qHome, 'home');
total = S.t - tStart;
write_results(S, total);
lay_lamps(ctrlDir, 'done');
S = snap(S, '03_final_layup.png');
S = snap_top(S, '04_glass_top_view.png');
S = outfeed(S);                                     % finished glass rolls into the stringer
S = snap(S, '05_module_to_stringer.png');
fclose(S.jfid);
if strcmp(getenv('LAYUP_QUIT_WHEN_DONE'), '1')
    wb_supervisor_simulation_quit(0);
end
end

%% ================= robot motion =================
function S = run_seg(S, seg)
n = max(1, ceil(seg.dur / S.dt - 1e-9));
q = S.qCmd;
for i = 1:n
    q = seg_eval(seg, i * S.dt, q, S.P);
    S = command(S, q);
    S = step(S);
end
end

function S = move_joint(S, qGoal, label)
seg = struct('label', label, 'type', 'joint', 'qA', S.qCmd, 'qB', S.qCmd + wrap_angle(qGoal - S.qCmd), ...
    'dur', max(1.875 * max(abs(wrap_angle(qGoal - S.qCmd))) / S.P.vJointMax, 0.25), 'TA', eye(4), 'TB', eye(4), 'vacuum', '');
S = run_seg(S, seg);
S = settle(S, seg.qB);
end

function S = settle(S, qGoal)
t0 = S.t;
while max(abs(S.q - qGoal)) > S.P.settleTol
    S = step(S);
    if S.t - t0 > 2
        lay_log(S.dir, 'WARNING: joints did not settle within 2 s (max error %.4f rad)', max(abs(S.q - qGoal)));
        break
    end
end
end

function S = hold_step(S)
S = command(S, S.qCmd);
S = step(S);
end

function S = command(S, q)
for i = 1:6, wb_motor_set_position(S.m{i}, q(i)); end
S.qCmd = q;
end

function q = read_q(S)
q = zeros(1, 6);
for i = 1:6, q(i) = wb_position_sensor_get_value(S.s{i}); end
end

%% ================= one simulation step: robot + PLC + vacuum + logging =================
function S = step(S)
if wb_robot_step(S.dtMs) == -1
    error('layup:stopped', 'Simulation stopped by Webots.');
end
S.t = wb_robot_get_time();
S.q = read_q(S);
S = plc_step(S);
Tt = S.Tw * ur5e_fk(S.q, S.P);                     % FK of the measured joint angles
if ~isempty(S.pad)
    p = pad_pos(S);                                 % pad position measured in the simulation
    e = norm(Tt(1:3, 4) - p);
    S.padErrMax = max(S.padErrMax, e);
else
    p = [NaN; NaN; NaN]; e = NaN;
end
if mod(S.logStep, 4) == 0, S = check_contacts(S); end
if S.held > 0                                       % vacuum on: the cell follows the real pad
    set_cell(S, S.held, tcp_meas(S) * S.rel);
end
S.logStep = S.logStep + 1;
if mod(S.logStep, 5) == 0
    fprintf(S.jfid, '%.3f,%d,%s,%s,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.4f\n', S.t, S.plc.cell, ...
        sprintf('%.5f,', S.qCmd), sprintf('%.5f,', S.q), Tt(1:3, 4), p, e * 1e3);
end
end

function S = check_contacts(S)
% Collision watch: contact points on the robot or any of its parts, except where its base
% stands on the pedestal (within 0.12 m of the base axis and 2 cm of the pedestal top).
% Self-collision of the arm is enabled in the world, so this also catches the arm hitting itself.
if ~S.contactsOn, return; end
try
    hits = zeros(0, 3);
    try                                             % Webots R2023b+ API
        cps = wb_supervisor_node_get_contact_points(S.robot, true);
        if isempty(cps), pts = zeros(0, 3); else, pts = reshape([cps.point], 3, [])'; end
    catch                                           % older API (deprecated)
        n = wb_supervisor_node_get_number_of_contact_points(S.robot, true);
        pts = zeros(n, 3);
        for i = 0:n - 1
            p = wb_supervisor_node_get_contact_point(S.robot, i); pts(i + 1, :) = p(:)';
        end
    end
    for i = 1:size(pts, 1)
        p = pts(i, :);
        if norm(p(1:2) - S.P.robotXYZ(1:2)) > 0.12 || p(3) > S.P.robotXYZ(3) + 0.02
            hits(end+1, :) = p; %#ok<AGROW>
        end
    end
catch e
    S.contactsOn = false;
    lay_log(S.dir, 'Collision watch unavailable (%s); continuing without it', e.message);
    return
end
if ~isempty(hits)
    S.nCollisions = S.nCollisions + 1;
    if ~S.homed, S.nStartContacts = S.nStartContacts + 1; end
    if S.t - S.lastCollisionLog > 1
        lay_log(S.dir, 'COLLISION at t = %.2f s: %d contact point(s), first at (%.3f, %.3f, %.3f) m', ...
            S.t, size(hits, 1), hits(1, :));
        S.lastCollisionLog = S.t;
    end
end
end

%% ================= feeder PLC (conveyor + photo-eye) =================
function S = plc_feed(S, n)
P = S.P;
S.plc.cell = n; S.plc.state = 'FEED';
set_cell(S, n, cell_T(P.spawnX, P.beltY + S.lat(n), P.beltTopZ + P.cellT/2, S.twist(n)));
S.plc.x = P.spawnX;
beam(S, false);
end

function S = plc_picked(S, n)
lay_log(S.dir, 'PLC: PICKED %d received at t = %.2f s', n, S.t);
beam(S, false);
if n < S.P.nCells, S = plc_feed(S, n + 1); else, S.plc.state = 'DONE'; end
end

function S = plc_step(S)
if ~strcmp(S.plc.state, 'FEED'), return; end
P = S.P; n = S.plc.cell;
S.plc.x = S.plc.x + P.beltSpeed * S.dt;            % belt runs
% photo-eye: the beam (x = sensorX, across the belt) is broken when the cell's front edge
% reaches it; the front edge of a twisted cell is at x + L/2 cos(yaw) + W/2 |sin(yaw)|
front = S.plc.x + P.cellL/2 * abs(cos(S.twist(n))) + P.cellW/2 * abs(sin(S.twist(n)));
if front >= P.sensorX
    S.plc.x = S.plc.x - (front - P.sensorX);        % belt stops at the beam
    S.plc.state = 'READY'; S.plc.tReady = S.t;
    beam(S, true);
    lay_log(S.dir, 'PLC: cell %d detected at the pick zone (t = %.2f s) -> READY %d', n, S.t, n);
end
set_cell(S, n, cell_T(S.plc.x, P.beltY + S.lat(n), P.beltTopZ + P.cellT/2, S.twist(n)));
end

function beam(S, broken)
if isempty(S.beam), return; end
if broken, wb_supervisor_field_set_sf_color(S.beam, [1 0.9 0]); else, wb_supervisor_field_set_sf_color(S.beam, [0.6 0 0]); end
end

%% ================= vacuum gripper =================
function S = grip(S, n)
Tt = tcp_meas(S);
Tc = get_cell(S, n);
S.rel = Tt \ Tc;                                    % cell pose in the pad frame, fixed while held
S.held = n;
off = norm(S.rel(1:2, 4));
lay_log(S.dir, 'Vacuum ON  cell %d at t = %.2f s (pad-to-cell-centre offset %.3f mm)', n, S.t, off * 1e3);
end

function [S, err] = release(S, n)
Tt = tcp_meas(S);
Tc = Tt * S.rel;
yaw = atan2(Tc(2, 1), Tc(1, 1));
Tc = cell_T(Tc(1, 4), Tc(2, 4), S.P.glassTopZ + S.P.cellT/2, yaw);   % lies flat on the glass
set_cell(S, n, Tc);
S.held = 0;
nominal = S.Tw * [S.C(n, 4); S.C(n, 5); 0; 1];
err.dx = Tc(1, 4) - nominal(1); err.dy = Tc(2, 4) - nominal(2);
err.pos = hypot(err.dx, err.dy);
err.ang = abs(wrap_angle(yaw - (S.P.placeYawDeg * pi/180 + atan2(S.Tw(2, 1), S.Tw(1, 1)))));
lay_log(S.dir, 'Vacuum OFF cell %d at t = %.2f s', n, S.t);
end

%% ================= poses / scene helpers =================
function T = cell_T(x, y, z, yaw)
T = [cos(yaw) -sin(yaw) 0 x; sin(yaw) cos(yaw) 0 y; 0 0 1 z; 0 0 0 1];
end

function set_cell(S, n, T)
wb_supervisor_field_set_sf_vec3f(S.cellT{n}, T(1:3, 4)');
wb_supervisor_field_set_sf_rotation(S.cellR{n}, rotm_to_axang(T(1:3, 1:3)));
end

function T = get_cell(S, n)
p = wb_supervisor_field_get_sf_vec3f(S.cellT{n});
r = wb_supervisor_field_get_sf_rotation(S.cellR{n});
v = r(1:3); v = v(:) / norm(v); K = [0 -v(3) v(2); v(3) 0 -v(1); -v(2) v(1) 0];
R = eye(3) + sin(r(4)) * K + (1 - cos(r(4))) * (K * K);
T = [R p(:); 0 0 0 1];
end

function [xy, yaw] = cell_pose(S, n)
T = S.Tw \ get_cell(S, n);                          % world -> D-H base frame
xy = T(1:2, 4)'; yaw = atan2(T(2, 1), T(1, 1));
end

function T = base_frame(yaw, xyz)
T = [cos(yaw) -sin(yaw) 0 xyz(1); sin(yaw) cos(yaw) 0 xyz(2); 0 0 1 xyz(3); 0 0 0 1];
end

function p = tcp_world(S, Tw)
T = Tw * ur5e_fk(S.q, S.P); p = T(1:3, 4);
end

function T = tcp_meas(S)
% TCP pose: orientation from FK of the measured joints, position measured on the PAD_TCP node
% (includes any physics effect such as joint compliance). FK only if PAD_TCP is unreachable.
T = S.Tw * ur5e_fk(S.q, S.P);
if ~isempty(S.pad), T(1:3, 4) = pad_pos(S); end
end

function p = pad_pos(S)
p = wb_supervisor_node_get_position(S.pad); p = p(:);
end

function n = need(def)
n = wb_supervisor_node_get_from_def(def);
if lay_isnull(n), error('layup:world', 'Node DEF %s not found in the world.', def); end
end

function pad = find_pad(robot)
% DEF PAD_TCP sits in the UR5e toolSlot. Try the DEF name first, then the toolSlot field.
pad = wb_supervisor_node_get_from_def('PAD_TCP');
if lay_isnull(pad), pad = wb_supervisor_node_get_from_def('UR5E.PAD_TCP'); end
if lay_isnull(pad)
    try
        f = wb_supervisor_node_get_field(robot, 'toolSlot');
        pad = wb_supervisor_field_get_mf_node(f, 1);
    catch
        pad = [];
    end
end
if lay_isnull(pad), pad = []; end
end

function apply_layout(S)
% Move the layup table, the module glass and the cell outlines to the positions in ur5e_params
% (experiments E4a/E4b change them).
for def = {'GLASS_TABLE', 'MODULE'}
    g = wb_supervisor_node_get_from_def(def{1});
    if ~lay_isnull(g)
        wb_supervisor_field_set_sf_vec3f(wb_supervisor_node_get_field(g, 'translation'), [S.P.glassXY S.P.glassTopZ]);
    end
end
C = place_positions(S.P);
for n = 1:size(C, 1)
    m = wb_supervisor_node_get_from_def(sprintf('MARK%d', n));
    if lay_isnull(m), m = wb_supervisor_node_get_from_def(sprintf('MODULE.MARK%d', n)); end
    if ~lay_isnull(m)                               % outlines are children of the glass
        wb_supervisor_field_set_sf_vec3f(wb_supervisor_node_get_field(m, 'translation'), [C(n, 4:5) - S.P.glassXY 0.0001]);
    end
end
end

function S = outfeed(S)
% After the layup the transfer belts move the finished glass (with its cells) over the outfeed
% rollers into the stringer: an animation of the next process step, done by the supervisor.
m = wb_supervisor_node_get_from_def('MODULE');
if lay_isnull(m), return; end
mf = wb_supervisor_node_get_field(m, 'translation');
p0 = wb_supervisor_field_get_sf_vec3f(mf); p0 = p0(:)';
cells = zeros(S.P.nCells, 3);
for n = 1:S.P.nCells
    c = wb_supervisor_field_get_sf_vec3f(S.cellT{n}); cells(n, :) = c(:)';
end
lay_log(S.dir, 'Transfer: finished glass with %d cells -> outfeed rollers -> stringer', S.P.nCells);
dist = S.P.outfeedEndX - p0(1); t0 = S.t; shot = false;
while true
    S = hold_step(S);
    tau = (S.t - t0) * S.P.outfeedSpeed / dist;
    sx = dist * quintic_s(min(tau, 1));             % smooth start and stop
    wb_supervisor_field_set_sf_vec3f(mf, p0 + [sx 0 0]);
    for n = 1:S.P.nCells
        wb_supervisor_field_set_sf_vec3f(S.cellT{n}, cells(n, :) + [sx 0 0]);
    end
    if ~shot && sx > 0.55, S = snap(S, '05a_module_on_outfeed.png'); shot = true; end
    if tau >= 1, break; end
end
lay_log(S.dir, 'Transfer done at t = %.2f s (glass now inside the stringer)', S.t);
end

function S = snap(S, name)
for k = 1:3, S = hold_step(S); end                  % let the view render
f = fullfile(S.res, name);
try
    wb_supervisor_export_image(f, 90);
    lay_log(S.dir, 'Screenshot: %s', f);
catch e
    lay_log(S.dir, 'Screenshot %s failed: %s', name, e.message);
end
end

function S = snap_top(S, name)
% Close-up of the glass from above (Viewpoint DEF VIEW), then the normal view again.
if lay_isnull(S.view), return; end
pf = wb_supervisor_node_get_field(S.view, 'position');
of = wb_supervisor_node_get_field(S.view, 'orientation');
p0 = wb_supervisor_field_get_sf_vec3f(pf); o0 = wb_supervisor_field_get_sf_rotation(of);
wb_supervisor_field_set_sf_vec3f(pf, [S.P.glassXY(1) S.P.glassXY(2) 0.85]);
wb_supervisor_field_set_sf_rotation(of, rotm_to_axang([0 -1 0; 0 0 1; -1 0 0]));   % look down, +y up
S = snap(S, name);
wb_supervisor_field_set_sf_vec3f(pf, p0); wb_supervisor_field_set_sf_rotation(of, o0);
S = hold_step(S);
end

%% ================= results =================
function write_results(S, total)
P = S.P; R = S.rows;
f = fullfile(S.res, 'results.csv');
fid = fopen(f, 'w');
fprintf(fid, ['cell,row,col,twist_deg,lateral_mm,t_ready_s,t_place_s,cycle_s,wait_s,pos_err_mm,dx_mm,dy_mm,ang_err_deg,fk_vs_meas_mm,' ...
    'q1_meas,q2_meas,q3_meas,q4_meas,q5_meas,q6_meas,q1_plan,q2_plan,q3_plan,q4_plan,q5_plan,q6_plan\n']);
for i = 1:size(R, 1)
    fprintf(fid, '%d,%d,%d,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.4f,%.4f,%.4f,%.4f,%.4f,%s\n', R(i, 1:14), ...
        strjoin(arrayfun(@(v) sprintf('%.4f', v), R(i, 15:26), 'UniformOutput', false), ','));
end
fclose(fid);
cyc = R(2:end, 8);
lay_log(S.dir, '------------------------------------------------------------');
lay_log(S.dir, 'DONE. %d cells laid in %.1f s (%.2f min). Experiment %s.', size(R, 1), total, total / 60, P.experiment);
lay_log(S.dir, ['Cycle time (cells 2-' num2str(size(R, 1)) '): mean %.2f s, min %.2f s, max %.2f s -> %.2f cells/min (target <= %.1f s: %s)'], ...
    mean(cyc), min(cyc), max(cyc), 60 / mean(cyc), P.targetCycle, pass_fail(mean(cyc) <= P.targetCycle));
lay_log(S.dir, 'Position error: mean %.3f mm, max %.3f mm (target <= %.1f mm: %s)', mean(R(:, 10)), max(R(:, 10)), ...
    P.targetPosMm, pass_fail(max(R(:, 10)) <= P.targetPosMm));
lay_log(S.dir, 'Orientation error: mean %.3f deg, max %.3f deg (target <= %.1f deg: %s)', mean(R(:, 13)), max(R(:, 13)), ...
    P.targetAngDeg, pass_fail(max(R(:, 13)) <= P.targetAngDeg));
lay_log(S.dir, 'FK vs measured pad position (whole run): max %.3f mm', max(R(:, 14)));
lay_log(S.dir, 'Joint angles at place, Webots vs MATLAB plan: max difference %.3f deg', max(max(abs(R(:, 15:20) - R(:, 21:26)))));
if S.contactsOn
    lay_log(S.dir, 'Collisions of the robot (itself or anything else), whole run: %d sample(s) with contact (%d of them at start-up, before HOME) -> %s', ...
        S.nCollisions, S.nStartContacts, pass_fail(S.nCollisions == 0));
else
    lay_log(S.dir, 'Collisions of the robot: NOT CHECKED (contact API unavailable)');
end
lay_log(S.dir, 'Results: %s', f);
end
