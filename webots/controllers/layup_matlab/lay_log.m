function lay_log(ctrlDir, fmt, varargin)
%LAY_LOG  Print a line to the Webots console AND append it to results/results.txt.
%   lay_log(ctrlDir, 'new') starts a new results.txt. The file is opened and closed for every
%   line, so it is complete even if MATLAB or Webots stops unexpectedly.
d = fullfile(ctrlDir, 'results');
if ~exist(d, 'dir'), mkdir(d); end
f = fullfile(d, 'results.txt');
if strcmp(fmt, 'new')
    c = clock;                                      % works in every MATLAB and Octave version
    fid = fopen(f, 'w'); fprintf(fid, 'UR5e solar cell layup - results log (%04d-%02d-%02d %02d:%02d)\n', c(1:5)); fclose(fid);
    return
end
msg = sprintf(fmt, varargin{:});
fprintf('%s\n', msg);
fid = fopen(f, 'a');
if fid > 0, fprintf(fid, '%s\n', msg); fclose(fid); end
end
