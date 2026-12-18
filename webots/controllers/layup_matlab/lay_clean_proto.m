function left = lay_clean_proto(ctrlDir, when)
%LAY_CLEAN_PROTO  Delete Webots' cached MATLAB prototype file(s) so the NEXT run (Reset, Reload or
%   a new Run) builds a fresh one.
%   Why: Webots' launcher.m builds protofile_matlab_<release>_webots_<version>.m in tempdir the
%   first time and connects. If that file already exists at the next start, launcher.m takes a
%   different branch, loadlibrary(libname, protofile, ...), which fails in recent MATLAB with
%   "Could not find file protofile_....h" (the file name is passed as text, not as a function
%   handle). Deleting the cached file every time avoids that branch. Called at the start and
%   right after the layup (not at Reset: the new MATLAB may already be building its file then);
%   every result goes to results.txt.
if nargin < 2, when = ''; end
pattern = 'protofile_matlab_*';
dirs = unique({tempdir, [getenv('TEMP') filesep], [getenv('TMP') filesep]});
left = 0; removed = 0; msgs = {};
for d = 1:numel(dirs)
    if numel(dirs{d}) < 2 || ~exist(dirs{d}, 'dir'), continue; end
    files = dir(fullfile(dirs{d}, pattern));
    for k = 1:numel(files)
        f = fullfile(dirs{d}, files(k).name);
        [~, fn] = fileparts(f);
        try, clear(fn); catch, end                  % release MATLAB's cached copy first
        for attempt = 1:3
            try
                ws = warning('off', 'all');
                delete(f);
                warning(ws);
            catch e
                warning(ws);
                msgs{end+1} = e.message; %#ok<AGROW>
            end
            if ~exist(f, 'file'), removed = removed + 1; break; end
            pause(0.2);
        end
        if exist(f, 'file'), left = left + 1; msgs{end+1} = ['still there: ' f]; end %#ok<AGROW>
    end
end
txt = sprintf('Prototype cache cleanup (%s): %d file(s) deleted, %d left', when, removed, left);
if ~isempty(msgs), txt = [txt ' - ' strjoin(unique(msgs), '; ')]; end
if left > 0
    txt = [txt '. To replay: close Webots, then in MATLAB: delete(fullfile(tempdir, ''protofile_matlab_*''))'];
end
try, lay_log(ctrlDir, '%s', txt); catch, fprintf('%s\n', txt); end
end
