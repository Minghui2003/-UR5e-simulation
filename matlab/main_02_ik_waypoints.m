%MAIN_02_IK_WAYPOINTS  Inverse kinematics for every waypoint of all 12 cells.
%   Prints manual Table 5.5 (cell 1) and the place joints of all cells, checks FK(IK) and that
%   the cup-down IK equals one of the 8 general solutions, reports the elbow range for twists
%   of -30..30 deg, and writes out/waypoints_joint_deg_<set>.csv for both D-H tables.
clear; clc;
fprintf('=== main_02: inverse kinematics for all waypoints ===\n');
for set = {'nominal', 'webots'}
    P = ur5e_params(set{1});
    C = place_positions(P);
    fid = fopen(fullfile(out_dir(), ['waypoints_joint_deg_' set{1} '.csv']), 'w');
    fprintf(fid, 'cell,row,col,waypoint,x,y,z,yaw_deg,q1,q2,q3,q4,q5,q6\n');
    worstFK = 0; worstGen = 0; elbow = [inf -inf];
    if strcmp(set{1}, 'nominal')
        fprintf('\nCell 1, twist 0 (manual Table 5.5), nominal D-H table:\n');
        fprintf('  %-10s %-7s %-22s %s\n', 'waypoint', 'motion', 'TCP x, y, z (m)', 'q1 ... q6 (deg)');
    end
    for n = 1:size(C, 1)
        W = layup_waypoints(n, P.pickXY, 0, P);
        q = P.qHome;
        for k = 1:numel(W)
            q = ur5e_ik_down(W(k).T, q, P);
            T = ur5e_fk(q, P);
            worstFK = max(worstFK, max(max(abs(T - W(k).T))));
            Q = ur5e_ik(W(k).T, P);
            worstGen = max(worstGen, min(max(abs(wrap_angle(Q - repmat(wrap_angle(q), size(Q, 1), 1))), [], 2)));
            elbow = [min(elbow(1), q(3)) max(elbow(2), q(3))];
            yaw = atan2(W(k).T(2, 1), W(k).T(1, 1));
            fprintf(fid, '%d,%d,%d,%s,%.4f,%.4f,%.4f,%.2f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f\n', ...
                n, C(n, 2), C(n, 3), W(k).name, W(k).T(1:3, 4), yaw * 180/pi, q * 180/pi);
            if n == 1 && strcmp(set{1}, 'nominal')
                fprintf('  %-10s %-7s %6.3f %6.3f %6.3f   %s\n', W(k).name, W(k).motion, W(k).T(1:3, 4), ...
                    sprintf('%7.1f', q * 180/pi));
            end
        end
    end
    fclose(fid);
    if strcmp(set{1}, 'nominal')
        fprintf('\nPlace pose joints for all 12 cells (nominal table):\n');
        q = P.qHome;
        for n = 1:size(C, 1)
            W = layup_waypoints(n, P.pickXY, 0, P);
            qp = ur5e_ik_down(W(5).T, [], P);
            fprintf('  cell %2d row %d  (%.4f, %.4f)  %s\n', n, C(n, 2), C(n, 4:5), sprintf('%7.1f', qp * 180/pi));
        end
    end
    % elbow range including incoming twists -30..30 deg and +-5 mm offsets
    for yaw = (-30:5:30) * pi/180
        for dy = [-0.005 0 0.005]
            W = layup_waypoints(1, P.pickXY + [0 dy], yaw, P);
            for k = 1:3
                q = ur5e_ik_down(W(k).T, [], P);
                elbow = [min(elbow(1), q(3)) max(elbow(2), q(3))];
            end
        end
    end
    fprintf('\n[%s] FK(IK) max error %.1e m -> %s\n', set{1}, worstFK, pass_fail(worstFK < 1e-9));
    fprintf('[%s] cup-down IK = one of the 8 general solutions, max diff %.1e rad -> %s\n', ...
        set{1}, worstGen, pass_fail(worstGen < 1e-9));
    fprintf('[%s] elbow q3 range %.1f .. %.1f deg (allowed %d..%d) -> %s\n', set{1}, elbow * 180/pi, ...
        P.elbowOkDeg, pass_fail(elbow(1)*180/pi >= P.elbowOkDeg(1) && elbow(2)*180/pi <= P.elbowOkDeg(2)));
    fprintf('[%s] wrote %s\n', set{1}, fullfile(out_dir(), ['waypoints_joint_deg_' set{1} '.csv']));
end

% All 8 general IK solutions for the place pose of cell 1 (manual 5.5)
P = ur5e_params('nominal');
W = layup_waypoints(1, P.pickXY, 0, P);
Q = ur5e_ik(W(5).T, P);
qd = ur5e_ik_down(W(5).T, [], P);
fprintf('\nAll %d general IK solutions, cell 1 place pose (deg):\n', size(Q, 1));
for j = 1:size(Q, 1)
    used = max(abs(wrap_angle(Q(j, :) - qd))) < 1e-9;
    tag = '';
    if used, tag = ' <- used (shoulder +1, elbow up, q5 = -90)'; end
    fprintf('  %d: %s%s\n', j, sprintf('%7.1f', Q(j, :) * 180/pi), tag);
end
if plots_enabled()
    figure('Name', '8 IK branches', 'Position', [50 50 1200 600]);
    for j = 1:size(Q, 1)
        subplot(2, 4, j); draw_arm(Q(j, :), P, [0.1 0.3 0.8]);
        plot3(W(5).T(1, 4), W(5).T(2, 4), W(5).T(3, 4), 'r*', 'MarkerSize', 10);
        axis equal; grid on; view(135, 25); title(sprintf('solution %d', j));
        xlim([-0.3 0.6]); ylim([-0.2 0.6]); zlim([-0.1 0.7]);
    end
    print(gcf, fullfile(out_dir(), 'fig_ik_8_branches.png'), '-dpng', '-r120');
end
