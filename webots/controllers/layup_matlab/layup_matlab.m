% LAYUP_MATLAB  Webots controller (MATLAB) of the UR5e solar cell layup station.
%   Webots starts MATLAB and runs this file because the UR5e node has
%   controller "layup_matlab". Everything happens in run_layup.m; this file only sets the
%   path and makes sure any error is written to results/results.txt (the Webots console
%   is hard to read).
ctrlDir = fileparts(mfilename('fullpath'));
addpath(fullfile(ctrlDir, '..', '..', '..', 'matlab'));   % shared kinematics + ur5e_params
addpath(ctrlDir);
% Webots' launcher fails on a RE-run if its cached prototype file still exists ("Could not find
% file protofile_....h"), so lay_clean_proto deletes it at the start (inside run_layup) and right
% after the layup. Reset/Reload then always finds no cached file and builds a fresh one.
try
    run_layup(ctrlDir);
catch err
    lay_log(ctrlDir, 'ERROR: %s', lay_err_text(err));
    try, lay_lamps(ctrlDir, 'fault'); catch, end
end
lay_clean_proto(ctrlDir, 'run finished - ready for Reset/Reload');
while wb_robot_step(16) ~= -1   % keep the simulation alive after the run; Webots ends it
end
