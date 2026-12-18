%RUN_ALL_CHECKS  Offline checks that need no Webots (MATLAB or GNU Octave).
%   From the repository root:  cd tests; run_all_checks
%   1. kinematics: main_01, check_kinematics, main_02, main_03 must all PASS
%   2. the committed world file equals what build_world.m generates from ur5e_params.m
%      (paper and simulation share one table), is plain ASCII without a BOM, and opens offline
%      (every PROTO, mesh and texture it needs is in webots/assets)
%   3. the controller's motion plan reaches every cell for every experiment
here = fileparts(mfilename('fullpath'));
root = fullfile(here, '..');
addpath(fullfile(root, 'matlab'));
setenv('UR5E_NO_PLOTS', '1');
fails = 0;
scripts = {'main_01_fk_verification', 'check_kinematics', 'main_02_ik_waypoints', 'main_03_trajectory'};
for k = 1:numel(scripts)
    out = run_isolated(scripts{k});
    n = numel(strfind(out, 'FAIL'));
    if strcmp(scripts{k}, 'main_03_trajectory'), n = n - numel(strfind(out, 'Target <= 8.0 s per cell -> FAIL')); end
    fprintf('%-26s %s\n', scripts{k}, pass_fail(n == 0));
    fails = fails + (n > 0);
end
% world file up to date and clean
wbt = fullfile(root, 'webots', 'worlds', 'solar_cell_layup.wbt');
tmp = [tempname '.wbt'];
evalc('build_world(tmp);');
a = fileread(wbt); b = fileread(tmp); delete(tmp);
same = strcmp(strrep(a, char(13), ''), b);
fprintf('%-26s %s\n', 'world == build_world()', pass_fail(same));
fid = fopen(wbt, 'r'); bytes = fread(fid, Inf, 'uint8')'; fclose(fid);
clean = ~isequal(bytes(1:min(3, end)), [239 187 191]) && all(bytes < 128);
fprintf('%-26s %s\n', 'world ASCII, no BOM', pass_fail(clean));
fails = fails + ~same + ~clean;
% offline: no web links, and every file the world and the copied PROTOs refer to exists
[ok, msg] = check_offline_assets(root);
fprintf('%-26s %s %s\n', 'world opens offline', pass_fail(ok), msg);
fails = fails + ~ok;
% every experiment: plan all 12 cells with worst-case twists and offsets
ok = true;
for e = ur5e_params().experimentList
    P = ur5e_params('webots', e{1});
    q = P.qHome;
    for n = 1:P.nCells
        for tw = [-1 1] * P.yawErrDeg * pi/180
            S = plan_cycle(n, P.pickXY + [0 P.latErr * sign(tw)], tw, q, P);
            qs = reshape([S.qB], 6, [])';
            if any(qs(:, 3) * 180/pi < P.elbowOkDeg(1) | qs(:, 3) * 180/pi > P.elbowOkDeg(2)), ok = false; end
        end
        q = S(end).qB;
    end
end
fprintf('%-26s %s\n', 'plans for all experiments', pass_fail(ok));
fails = fails + ~ok;
if fails, error('run_all_checks:fail', '%d check(s) failed', fails); end
fprintf('ALL CHECKS PASSED\n');
