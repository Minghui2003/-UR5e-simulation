function d = out_dir()
%OUT_DIR  Folder for CSV files and figures written by the main_* scripts (matlab/out).
d = fullfile(fileparts(mfilename('fullpath')), 'out');
if ~exist(d, 'dir'), mkdir(d); end
end
