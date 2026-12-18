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
%          3. remove stale files in tempdir  4. build + load the Controller library exactly like
%          Webots' launcher.m does in a real run.
ok = false;
if nargin < 1 || isempty(webotsHome)
    webotsHome = getenv('WEBOTS_HOME');
    if isempty(webotsHome), webotsHome = 'C:\Program Files\Webots'; end
end
fprintf('\n=== Webots <-> MATLAB link check ===\n');
fprintf('1. MATLAB %s (%s), Webots folder: %s\n', version('-release'), computer('arch'), webotsHome);
% Several MATLAB versions? Webots starts ONE of them (Webots: Tools > Preferences > General >
% "MATLAB command", or the newest it finds). The compiler add-on is per version, so this check
% must run in that same version.
if ispc
    rel = dir(fullfile(getenv('ProgramFiles'), 'MATLAB', 'R20*'));
    names = {rel([rel.isdir]).name};
    if numel(names) > 1
        fprintf(['   WARNING: %d MATLAB versions are installed: %s.\n' ...
                 '   This check runs in R%s. Webots uses the "MATLAB command" in Webots > Tools > Preferences >\n' ...
                 '   General (if empty: usually the newest, %s). The compiler add-on must be installed in THAT\n' ...
                 '   version, or set the MATLAB command to this one: %s\n'], numel(names), strjoin(names, ', '), ...
                 version('-release'), names{end}, fullfile(matlabroot, 'bin', 'matlab.exe'));
    end
end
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

% --- 4. what Webots' launcher.m does in a real run: build + load the Controller library ------
% (Webots' own "test mode" cannot be used on Windows: it asks cmd.exe for the version with a
% forward-slash path, gets "'msys64' is not recognized...", and puts that text in a file name.)
fprintf('4. Building and loading the Webots Controller library like launcher.m (30-60 s)...\n');
here = pwd;
addpath(fullfile(webotsHome, 'lib', 'controller', 'matlab'));
if ispc
    setenv('MINGWROOT', fullfile(webotsHome, 'msys64', 'mingw64'));
    bin = fullfile(webotsHome, 'msys64', 'mingw64', 'bin');
    addpath(bin);
    % Controller.dll needs the other DLLs in this folder; Windows finds them through PATH
    % (Webots adds it to PATH when it starts MATLAB, so do the same here)
    if isempty(strfind(lower(getenv('PATH')), lower(bin))) %#ok<STREMP>
        setenv('PATH', [bin pathsep getenv('PATH')]);
    end
    dllFound = exist(fullfile(bin, 'Controller.dll'), 'file') == 2 || ...
               exist(fullfile(webotsHome, 'lib', 'controller', 'Controller.dll'), 'file') == 2;
    fprintf('   Controller.dll present: %s\n', mat2str(dllFound));
    if exist(fullfile(webotsHome, 'lib', 'controller', 'Controller.dll'), 'file') == 2
        addpath(fullfile(webotsHome, 'lib', 'controller'));
        setenv('PATH', [fullfile(webotsHome, 'lib', 'controller') pathsep getenv('PATH')]);
    end
    libname = 'Controller';
else
    addpath(fullfile(webotsHome, 'lib', 'controller'));
    libname = 'libController';
end
proto = 'protofile_matlab_linkcheck';
hdr = {'accelerometer', 'altimeter', 'brake', 'camera', 'compass', 'connector', 'console', 'device', ...
       'display', 'distance_sensor', 'emitter', 'gps', 'gyro', 'inertial_unit', 'joystick', 'keyboard', ...
       'led', 'lidar', 'light_sensor', 'motor', 'mouse', 'pen', 'position_sensor', 'radar', ...
       'range_finder', 'receiver', 'robot', 'skin', 'speaker', 'supervisor', 'touch_sensor', 'vacuum_gripper'};
args = {};
for k = 1:numel(hdr), args = [args, {'addheader', [hdr{k} '.h']}]; end %#ok<AGROW>
args = [args, {'addheader', ['utils' filesep 'motion.h'], 'addheader', ['utils' filesep 'system.h']}];
msg = '';
try
    if libisloaded('libController'), unloadlibrary('libController'); end
    cd(tempdir);
    msg = evalc('loadlibrary(libname, ''allincludes.h'', ''mfilename'', proto, ''alias'', ''libController'', args{:})');
    ok = libisloaded('libController') && any(strcmp(libfunctions('libController'), 'wb_robot_step'));
catch e
    msg = e.message;
end
try, unloadlibrary('libController'); catch, end
cd(here);
for f = dir(fullfile(tempdir, '*linkcheck*'))'            % let the real run build its own copy
    if exist(fullfile(tempdir, f.name), 'file'), try, delete(fullfile(tempdir, f.name)); catch, end, end
end
if ok
    fprintf(['   Controller library built and loaded, wb_robot_step found -> OK\n\n' ...
             'PASS: MATLAB can talk to Webots. Now: close every Webots window, open\n' ...
             'webots/worlds/solar_cell_layup.wbt, press Run.\n']);
else
    fprintf('   loadlibrary failed: %s\n\nFAIL: copy everything above and send it.\n', strtrim(msg));
end
end
