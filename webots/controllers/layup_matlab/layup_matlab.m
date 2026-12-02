% LAYUP_MATLAB  Webots controller (MATLAB) of the UR5e solar cell layup station.
%   Webots starts MATLAB and runs this file because the UR5e node has
%   controller "layup_matlab". Everything happens in run_layup.m; this file only sets the
%   path and makes sure any error is written to results/results.txt (the Webots console
%   is hard to read).
ctrlDir = fileparts(mfilename('fullpath'));
addpath(fullfile(ctrlDir, '..', '..', '..', 'matlab'));   % shared kinematics + ur5e_params
addpath(ctrlDir);
% With MATLAB R2026b + Webots R2025a a cached prototype file in tempdir can fail to load on
% the next run ("Could not find file protofile_..."). Deleting it makes Webots rebuild it.
try, delete(fullfile(tempdir, 'protofile_matlab_*')); catch, end
try
    run_layup(ctrlDir);
catch err
    lay_log(ctrlDir, 'ERROR: %s', lay_err_text(err));
    try, lay_lamps(ctrlDir, 'fault'); catch, end
end
while wb_robot_step(16) ~= -1   % keep the simulation alive after the run; Webots ends it
end
