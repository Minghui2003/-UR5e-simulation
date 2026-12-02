%MAIN_01_FK_VERIFICATION  Step 2 of the project: is our D-H model the robot we simulate?
%   1. Prints the D-H tables (nominal UR values and as-built Webots values).
%   2. FK at HOME and two reference poses -> must equal manual Table 5.3 to 4 decimals.
%   3. Compares D-H FK with the Webots UR5e PROTO chain (webots_proto_fk) for base yaw
%      0 and pi -> finds the base-yaw offset and the flange axis convention.
%   4. Optional: compares with MathWorks loadrobot('universalUR5e') if the toolbox exists.
clear; clc;
fprintf('=== main_01: forward kinematics verification ===\n\n');
Pn = ur5e_params('nominal');  Pw = ur5e_params('webots');
fprintf('D-H table (standard convention, A = Rz(th) Tz(d) Tx(a) Rx(al))\n');
fprintf(' i |  d nominal  a nominal | d Webots   a Webots  | alpha (deg)\n');
for i = 1:6
    fprintf(' %d | %9.4f %9.4f | %9.4f %9.4f | %6.1f\n', i, Pn.d(i), Pn.a(i), Pw.d(i), Pw.a(i), Pn.alpha(i)*180/pi);
end
fprintf('tool: flange -> pad face = Tz(%.3f)\n\n', Pn.toolLen);

% --- 2. reference poses (manual Table 5.3) ---
ref = [  0   0  0    0    0  0  -0.8172 -0.3329 0.0628  90 0  0;
         0 -90 90  -90  -90  0  -0.4919 -0.1333 0.3879 180 0 90;
        30 -60 80 -110  -90 45  -0.5229 -0.4558 0.1968 180 0 75];
fprintf('Reference poses with the NOMINAL table (manual Table 5.3):\n');
worst = 0;
for k = 1:3
    T = ur5e_fk(ref(k, 1:6) * pi/180, Pn);
    rpy = rpy_zyx(T(1:3, 1:3)) * 180/pi;
    rpy(1) = mod(rpy(1), 360);                       % roll 180 printed as 180, not -180
    e = max(abs([T(1:3, 4)' - ref(k, 7:9), wrap_angle((rpy - ref(k, 10:12))*pi/180)]));
    worst = max(worst, e);
    fprintf('  q = (%4d %4d %4d %4d %4d %4d) deg -> p = (%8.4f %8.4f %8.4f) m, rpy = (%6.1f %5.1f %6.1f)\n', ...
        ref(k, 1:6), T(1:3, 4), rpy);
end
Th = ur5e_fk(Pn.qHome, Pn);
fprintf('\n0T_TCP at HOME (compare with your hand calculation):\n'); disp(round(Th * 1e4) / 1e4);
fprintf('Largest difference to the manual: %.1e  -> %s\n\n', worst, pass_fail(worst < 1e-4));

% --- 3. D-H vs the Webots PROTO ---
fprintf('D-H model vs Webots UR5e PROTO (500 random joint vectors, pad position error):\n');
rand('seed', 7);                                     %#ok<RAND> works in MATLAB and Octave
Qr = (rand(500, 6) - 0.5) * 2 * pi;
best = inf;
for set = {'nominal', 'webots'}
    P = ur5e_params(set{1});
    for yaw = [0 pi]
        B = [cos(yaw) -sin(yaw) 0 0; sin(yaw) cos(yaw) 0 0; 0 0 1 0; 0 0 0 1];
        ep = 0; er = 0;
        for k = 1:size(Qr, 1)
            Tw = webots_proto_fk(Qr(k, :), false);           % Webots node frame, D-H flange axes
            Tw = Tw * [eye(3) [0; 0; P.toolLen]; 0 0 0 1];
            Td = B * ur5e_fk(Qr(k, :), P);
            ep = max(ep, norm(Tw(1:3, 4) - Td(1:3, 4)));
            er = max(er, max(max(abs(Tw(1:3, 1:3) - Td(1:3, 1:3)))));
        end
        fprintf('  %-8s table, base yaw %5.1f deg: max position error %9.3g mm, max rotation-matrix error %.1e\n', ...
            set{1}, yaw*180/pi, ep*1000, er);
        if strcmp(set{1}, 'webots') && ep < best, best = ep; bestYaw = yaw; end
    end
end
fprintf(['  RESULT: Webots UR5e frame = D-H base frame turned by %.0f deg about z.\n' ...
         '          toolSlot frame = D-H flange frame * Rx(-90 deg): the tool axis is toolSlot +y.\n' ...
         '          The world turns the robot node by 180 deg, so D-H base frame = world frame.\n' ...
         '          Nominal table differs from the PROTO by ~2 mm (PROTO rounds lengths to 1 mm):\n' ...
         '          the controller uses the as-built table -> %s\n\n'], bestYaw*180/pi, pass_fail(best < 1e-5));

% --- 4. optional MathWorks model ---
if exist('loadrobot', 'file') == 2
    try
        rb = loadrobot('universalUR5e', 'DataFormat', 'row');
        Tl = getTransform(rb, Pn.qHome, rb.BodyNames{end});
        Tf = ur5e_fk(Pn.qHome, Pn, true);
        fprintf('MathWorks universalUR5e flange at HOME: (%.4f %.4f %.4f); ours: (%.4f %.4f %.4f)\n', ...
            Tl(1:3, 4), Tf(1:3, 4));
        fprintf('(a 180 deg base turn and a different flange frame are expected, see section 3)\n');
    catch e
        fprintf('loadrobot check skipped: %s\n', e.message);
    end
else
    fprintf('Robotics System Toolbox not found: loadrobot cross-check skipped (optional).\n');
end

