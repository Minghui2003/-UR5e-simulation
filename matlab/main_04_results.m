%MAIN_04_RESULTS  Analyse a Webots run (results.csv written by the layup_matlab controller).
%   Default file: ../webots/controllers/layup_matlab/results/results.csv. To analyse a copy
%   (e.g. results_E2_fast.csv) set resultsFile before running this script.
%   Prints cycle time, throughput, placement and orientation errors, FK vs measured pad
%   position, and the Webots-vs-MATLAB joint difference at the place poses (closed loop:
%   MATLAB predicts, Webots executes, MATLAB compares). Saves out/fig_results.png.
if ~exist('resultsFile', 'var')
    resultsFile = fullfile(fileparts(mfilename('fullpath')), '..', 'webots', 'controllers', 'layup_matlab', 'results', 'results.csv');
end
fprintf('=== main_04: results of %s ===\n', resultsFile);
[D, cols] = read_results_csv(resultsFile);
c = @(name) D(:, col_of(cols, name));
P = ur5e_params('webots');
cyc = c('cycle_s'); cyc2 = cyc(2:end);
fprintf('Cells laid: %d\n', size(D, 1));
fprintf('Cycle time cells 2-%d: mean %.2f s, min %.2f, max %.2f, std %.2f -> %.2f cells/min\n', ...
    size(D, 1), mean(cyc2), min(cyc2), max(cyc2), std(cyc2), 60 / mean(cyc2));
fprintf('Waiting for the conveyor: mean %.2f s per cell\n', mean(c('wait_s')));
fprintf('Full layup: %.1f s from start to last placement\n', max(c('t_place_s')));
fprintf('Position error: mean %.3f mm, max %.3f mm (target %.1f) -> %s\n', mean(c('pos_err_mm')), max(c('pos_err_mm')), ...
    P.targetPosMm, pass_fail(max(c('pos_err_mm')) <= P.targetPosMm));
fprintf('Orientation error: mean %.3f deg, max %.3f deg (target %.1f) -> %s\n', mean(c('ang_err_deg')), max(c('ang_err_deg')), ...
    P.targetAngDeg, pass_fail(max(c('ang_err_deg')) <= P.targetAngDeg));
fprintf('Incoming twist corrected: %.1f .. %.1f deg\n', min(c('twist_deg')), max(c('twist_deg')));
fprintf('FK vs measured pad position: max %.3f mm\n', max(c('fk_vs_meas_mm')));
qm = D(:, col_of(cols, 'q1_meas'):col_of(cols, 'q6_meas'));
qp = D(:, col_of(cols, 'q1_plan'):col_of(cols, 'q6_plan'));
fprintf('Joint angles at place, Webots measured vs MATLAB plan: max difference %.3f deg -> %s (< 1 deg)\n', ...
    max(abs(qm(:) - qp(:))), pass_fail(max(abs(qm(:) - qp(:))) < 1));
% compare with the offline prediction for the same experiment
R = predict_layup(P, c('twist_deg')');
fprintf('Predicted (main_03 model) mean time between placements %.2f s vs measured %.2f s (difference %.2f s = settling)\n', ...
    mean(R.cycle(2:end)), mean(cyc2), mean(cyc2) - mean(R.cycle(2:end)));
if plots_enabled()
    figure('Name', 'Layup results', 'Position', [60 60 1000 650]);
    subplot(2, 2, 1); bar(c('cell'), cyc); hold on; plot([0.5 size(D, 1) + 0.5], [1 1] * P.targetCycle, 'r--');
    xlabel('cell'); ylabel('cycle time (s)'); title('Time between placements'); grid on;
    subplot(2, 2, 2); bar(c('cell'), c('pos_err_mm')); hold on; plot([0.5 size(D, 1) + 0.5], [1 1] * P.targetPosMm, 'r--');
    xlabel('cell'); ylabel('position error (mm)'); title('Placement error'); grid on;
    subplot(2, 2, 3); plot(c('twist_deg'), c('ang_err_deg'), 'o', 'LineWidth', 1.5); grid on;
    xlabel('incoming twist (deg)'); ylabel('orientation error (deg)'); title('Twist correction');
    subplot(2, 2, 4); plot(c('dx_mm'), c('dy_mm'), 'x', 'LineWidth', 1.5, 'MarkerSize', 10); grid on; axis equal;
    xlabel('dx (mm)'); ylabel('dy (mm)'); title('Placement scatter');
    print(gcf, fullfile(out_dir(), 'fig_results.png'), '-dpng', '-r120');
end
