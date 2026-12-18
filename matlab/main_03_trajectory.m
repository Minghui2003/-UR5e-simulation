%MAIN_03_TRAJECTORY  Quintic trajectory of one cycle, joint speed check, cycle-time prediction.
%   Uses plan_cycle.m, the same planner the Webots controller executes.
clear; clc;
fprintf('=== main_03: trajectory and predicted cycle time ===\n');
P = ur5e_params('webots');
R = predict_layup(P);
fprintf('Speed limits: %.2f rad/s joint, %.2f m/s linear, %.2f s vacuum dwell\n', P.vJointMax, P.vLinear, P.gripDwell);
fprintf('\nCell 1 plan:\n');
for k = 1:numel(R.segs)
    fprintf('  %-11s %-6s %5.2f s\n', R.segs(k).label, R.segs(k).type, R.segs(k).dur);
end
fprintf('\n cell | robot motion (s) | wait for conveyor (s) | time between placements (s)\n');
for n = 1:numel(R.cycle)
    fprintf('  %2d  |      %5.2f       |        %5.2f          |      %5.2f\n', n, R.robotCycle(n), R.wait(n), R.cycle(n));
end
fprintf('Mean robot cycle %.2f s, mean time between placements (cells 2-12) %.2f s\n', ...
    mean(R.robotCycle), mean(R.cycle(2:end)));
fprintf('12-cell layup predicted in %.1f s (%.2f min), throughput %.2f cells/min\n', ...
    R.total, R.total/60, 60 / mean(R.cycle(2:end)));
fprintf('Target <= %.1f s per cell -> %s\n', P.targetCycle, pass_fail(mean(R.cycle(2:end)) <= P.targetCycle));
fprintf('\nSpeed trade-off (manual 6.5 / experiment E2):\n');
for e = {'E1_baseline', 'E2_medium', 'E2_fast'}
    Pe = ur5e_params('webots', e{1}); Re = predict_layup(Pe);
    fprintf('  %-12s %.1f rad/s, %.2f m/s -> robot cycle %.2f s, between placements %.2f s\n', ...
        e{1}, Pe.vJointMax, Pe.vLinear, mean(Re.robotCycle), mean(Re.cycle(2:end)));
end

% sample the cell-1 trajectory every 16 ms
dt = 0.016; q = P.qHome; tq = []; Q = []; X = [];
t0 = 0;
for k = 1:numel(R.segs)
    S = R.segs(k);
    for t = 0:dt:S.dur
        q = seg_eval(S, t, q, P);
        tq(end+1) = t0 + t; Q(end+1, :) = q; T = ur5e_fk(q, P); X(end+1, :) = T(1:3, 4)'; %#ok<AGROW>
    end
    t0 = t0 + S.dur;
end
V = diff(Q) ./ repmat(diff(tq)', 1, 6);
V(~isfinite(V)) = 0;
fprintf('\nPeak joint speed in the sampled cycle: %.2f rad/s (limit %.2f) -> %s\n', max(abs(V(:))), ...
    P.vJointMax, pass_fail(max(abs(V(:))) <= P.vJointMax * 1.02));
if plots_enabled()
    figure('Name', 'Joint trajectory', 'Position', [50 50 900 650]);
    subplot(2, 1, 1); plot(tq, Q * 180/pi, 'LineWidth', 1.3); grid on;
    ylabel('joint angle (deg)'); legend('q1','q2','q3','q4','q5','q6', 'Location', 'eastoutside');
    title('Cell 1 layup cycle, quintic segments');
    subplot(2, 1, 2); plot(tq(2:end), V, 'LineWidth', 1.1); hold on; grid on;
    plot(tq([1 end]), [1 1] * P.vJointMax, 'r--', tq([1 end]), -[1 1] * P.vJointMax, 'r--');
    xlabel('time (s)'); ylabel('joint speed (rad/s)');
    print(gcf, fullfile(out_dir(), 'fig_joint_trajectory.png'), '-dpng', '-r120');
    figure('Name', 'TCP path', 'Position', [100 100 800 600]);
    plot3(X(:, 1), X(:, 2), X(:, 3), 'b-', 'LineWidth', 1.5); hold on; grid on; axis equal;
    plot3(P.pickXY(1), P.pickXY(2), 0, 'go', 'MarkerSize', 10, 'MarkerFaceColor', 'g');
    C = place_positions(P);
    plot3(C(:, 4), C(:, 5), zeros(size(C, 1), 1), 'rs', 'MarkerSize', 8, 'MarkerFaceColor', 'r');
    draw_arm(P.qHome, P, [0.5 0.5 0.5]);
    xlabel('x (m)'); ylabel('y (m)'); zlabel('z (m)'); view(130, 30);
    title('TCP path: pick (green) -> cell 1 (first red square)');
    print(gcf, fullfile(out_dir(), 'fig_tcp_path.png'), '-dpng', '-r120');
end
