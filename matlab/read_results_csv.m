function [D, cols] = read_results_csv(file)
%READ_RESULTS_CSV  Numeric table + column names from the controller's results.csv.
fid = fopen(file, 'r');
if fid < 0, error('read_results_csv:open', 'Cannot open %s', file); end
cols = strsplit(fgetl(fid), ',');
fclose(fid);
if exist('readmatrix', 'file')                      % MATLAB
    D = readmatrix(file, 'NumHeaderLines', 1);
else                                                % GNU Octave
    D = dlmread(file, ',', 1, 0);
end
end
