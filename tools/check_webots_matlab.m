function ok = check_webots_matlab(webotsHome)
%CHECK_WEBOTS_MATLAB  Checks (and where possible fixes) the MATLAB <-> Webots link on this PC.
%   Run in MATLAB from the repository folder:   cd tools; check_webots_matlab
%   or, if Webots is not in C:\Program Files\Webots:  check_webots_matlab('D:\Webots')
%
%   Webots starts MATLAB and runs its launcher.m, which loads Webots' Controller library with
%   loadlibrary. The first time on a PC, loadlibrary must COMPILE a small interface file, so
%   MATLAB needs a C compiler (free: "MATLAB Support for MinGW-w64 C/C++/Fortran Compiler").
%   Without it Webots shows: "Error using loadlibrary: Supported compiler not detected".
%
%   Steps: 1. MATLAB version  2. C compiler (selects MinGW automatically if it is installed)
%          3. remove stale files in tempdir  4. Webots' own launcher test ("Test successful").
ok = false;
if nargin < 1 || isempty(webotsHome)
    webotsHome = getenv('WEBOTS_HOME');
    if isempty(webotsHome), webotsHome = 'C:\Program Files\Webots'; end
end
fprintf('\n=== Webots <-> MATLAB link check ===\n');
fprintf('1. MATLAB %s (%s), Webots folder: %s\n', version('-release'), computer('arch'), webotsHome);
launcher = fullfile(webotsHome, 'lib', 'controller', 'matlab', 'launcher.m');
if ~exist(launcher, 'file')
    fprintf('   FAIL: %s not found. Pass the Webots folder: check_webots_matlab(''D:\\path\\to\\Webots'')\n', launcher);
    return
end

% --- 2. C compiler ---------------------------------------------------------------------
cc = mex.getCompilerConfigurations('C', 'Selected');
if isempty(cc)
    fprintf('2. C compiler: none selected. Looking for MinGW-w64...\n');
    installed = false;
    try
        a = matlab.addons.installedAddons;
        installed = any(strcmp(a.Identifier, 'ML_MINGW')) || any(contains(a.Name, 'MinGW'));
    catch
    end
    if installed || ~isempty(getenv('MW_MINGW64_LOC'))
        fprintf('   MinGW-w64 is installed: selecting it (mex -setup C)...\n');
        try
            mex('-setup', 'C');
        catch e
            fprintf('   mex -setup C failed: %s\n', e.message);
        end
        cc = mex.getCompilerConfigurations('C', 'Selected');
    end
    if isempty(cc)
        fprintf(['   FAIL: no C compiler. Install the free add-on, then run this check again:\n' ...
                 '     MATLAB  Home tab -> Add-Ons -> Get Add-Ons -> search "MinGW" ->\n' ...
                 '     "MATLAB Support for MinGW-w64 C/C++/Fortran Compiler" -> Install\n' ...
                 '     (needs a MathWorks account login; it is free). Then restart MATLAB.\n' ...
                 '   Opening the Add-On Explorer for you...\n']);
        try, matlab.internal.addons.showAddon('ML_MINGW'); catch, try, com.mathworks.addons.AddonsLauncher.showExplorer('MinGW'); catch, end, end
        return
    end
end
fprintf('2. C compiler: %s  -> OK\n', cc(1).Name);

% --- 3. stale files from failed runs -----------------------------------------------------
stale = [dir(fullfile(tempdir, 'protofile_matlab_*')); dir(fullfile(tempdir, '*_thunk_*')); dir(fullfile(tempdir, 'webots_matlab_lock'))];
for k = 1:numel(stale)
    try, delete(fullfile(tempdir, stale(k).name)); catch, end
end
fprintf('3. Removed %d stale file(s) from %s\n', numel(stale), tempdir);

% --- 4. Webots' own launcher test (test mode: builds and loads the library) ------------------
fprintf('4. Running Webots'' launcher test (30-60 s the first time)...\n');
here = pwd;
oldHome = getenv('WEBOTS_HOME'); oldName = getenv('WEBOTS_CONTROLLER_NAME');
setenv('WEBOTS_HOME', webotsHome); setenv('WEBOTS_CONTROLLER_NAME', '');
log = '';
try
    assignin('base', 'WB_LAUNCHER_FILE__', launcher);        % run it like Webots does: base workspace
    log = evalc('evalin(''base'', ''run(WB_LAUNCHER_FILE__)'')');
    evalin('base', 'clear WB_LAUNCHER_FILE__');
    ok = contains(log, 'Test successful');
catch e
    log = [log newline 'ERROR: ' e.message];
end
cd(here); setenv('WEBOTS_HOME', oldHome); setenv('WEBOTS_CONTROLLER_NAME', oldName);
try, unloadlibrary('libController'); catch, end
fprintf('%s\n', strtrim(log));
if ok
    fprintf(['\nPASS: MATLAB can talk to Webots. Now: close every Webots window, open\n' ...
             'webots/worlds/solar_cell_layup.wbt, press Run.\n']);
else
    fprintf('\nFAIL: copy everything above and send it.\n');
end
end
