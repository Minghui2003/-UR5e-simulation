function P = ur5e_params(dhSet, experiment)
%UR5E_PARAMS  The single source of truth for every number in the project.
%   P = ur5e_params()                    as-built (Webots) D-H table; experiment from env
%                                        LAYUP_EXPERIMENT, else the first word of
%                                        webots/controllers/layup_matlab/experiment.txt,
%                                        else 'E2_medium'
%   P = ur5e_params('nominal')           official Universal Robots D-H table (paper)
%   P = ur5e_params('webots', 'E2_fast') pick an experiment by name
%
%   Matches Table 4.3 (station) and Table 5.1 (D-H) of the project manual.
%   The MATLAB scripts, the Webots controller, the world generator
%   (build_world.m) and docs/station_table.md all read this file.
%   Distances in metres, angles in radians unless the name ends in Deg.

if nargin < 1 || isempty(dhSet), dhSet = 'webots'; end
if nargin < 2 || isempty(experiment)
    experiment = getenv('LAYUP_EXPERIMENT');        % 1. environment variable (automation)
    f = fullfile(fileparts(mfilename('fullpath')), '..', 'webots', 'controllers', 'layup_matlab', 'experiment.txt');
    if isempty(experiment) && exist(f, 'file')      % 2. first word of experiment.txt
        txt = strtrim(fileread(f));
        if ~isempty(txt), experiment = strtok(txt); end
    end
    if isempty(experiment), experiment = 'E2_medium'; end     % 3. default: medium speed
end

%% 1. Robot: standard D-H, A_i = Rz(theta) Tz(d) Tx(a) Rx(alpha)
% Official UR5e values (universal-robots.com D-H page) -> report, hand calculations.
P.dhNominal.d     = [0.1625 0 0 0.1333 0.0997 0.0996];
P.dhNominal.a     = [0 -0.425 -0.3922 0 0 0];
P.dhNominal.alpha = [pi/2 0 0 pi/2 -pi/2 0];
% As-built values of the Webots R2025a UR5e PROTO (its link lengths are rounded to 1 mm).
% main_01 shows this table reproduces the PROTO to 1e-6 m, the nominal one only to ~2 mm.
P.dhWebots.d      = [0.163 0 0 0.134 0.100 0.100];
P.dhWebots.a      = [0 -0.425 -0.392 0 0 0];
P.dhWebots.alpha  = P.dhNominal.alpha;

P.dhSet = dhSet;
switch dhSet
    case 'nominal', D = P.dhNominal;
    case 'webots',  D = P.dhWebots;
    otherwise, error('ur5e_params:dhSet', 'dhSet must be ''nominal'' or ''webots''.');
end
P.d = D.d; P.a = D.a; P.alpha = D.alpha;

P.toolLen   = 0.100;                          % flange -> suction-pad face (TCP), along flange z
P.qHomeDeg  = [0 -90 90 -90 -90 0];
P.qHome     = P.qHomeDeg * pi/180;
P.qMaxVel   = [3.14 3.14 3.14 6.28 6.28 6.28]; % PROTO motor limits (rad/s)
P.qMin      = [-2*pi -2*pi -pi -2*pi -2*pi -2*pi];
P.qMax      = -P.qMin;
P.elbowOkDeg = [30 160];   % away from stretched (q3 = 0) and folded (~165) poses; E4b needs 44

% Webots placement of the robot. The UR D-H base frame is turned 180 deg about z from the
% Webots UR5e frame, so rotating the robot node by pi makes D-H base frame == world frame.
P.robotXYZ     = [0 0 0];
P.robotNodeYaw = pi;
P.baseYaw      = P.robotNodeYaw + pi;          % yaw of D-H frame 0 in the world (= 2*pi = 0)
% toolSlot frame -> D-H flange frame: Rx(+90 deg) (PROTO tool axis is toolSlot +y)

%% 2. Station layout (manual Table 4.3), robot base = world origin, z up
P.floorZ        = -0.75;                      % robot on a 0.75 m pedestal
P.cellL = 0.182; P.cellW = 0.091; P.cellT = 0.002; P.cellMass = 0.006;
P.padAboveCell  = 0.001;                      % TCP 1 mm above cell centre (= top face)

P.beltY         = -0.45;  P.beltTopZ = 0.0;  P.beltWidth = 0.22;
P.beltXRange    = [-1.45 0.65];               % the belt starts inside the cell tester/sorter
P.testerFaceX   = -1.30;                      % outlet face of the tester (cells come out here)
P.spawnX        = -1.40;  P.beltSpeed = 0.35;  % m/s; a new cell appears inside the tester
P.pickXY        = [0.35 -0.45];               % nominal cell centre at the pick zone
P.sensorX       = 0.441;  P.sensorSide = 0.16; P.sensorZ = 0.001;  % photo-eye beam along -y

P.glassXY       = [0.45 0.35]; P.glassSize = [0.40 0.44]; P.glassTopZ = 0.0; P.glassT = 0.004;
P.rows = 2; P.cols = 3; P.gap = 0.002;        % 6 cells: a 2 x 3 mini module
P.nCells = P.rows * P.cols;
% after the layup the finished glass rolls over the outfeed rollers into the stringer (animation)
P.outfeedSpeed  = 0.25; P.outfeedEndX = 2.45;
P.placeYawDeg   = 90;                         % every cell turned to 90 deg on the glass

P.approach = 0.100; P.lift = 0.150; P.hover = 0.100;   % straight-line moves near cells

%% 3. Motion and incoming-part variation
P.vJointMax  = 2.5;   % rad/s, peak joint speed of quintic joint moves (medium speed)
P.vLinear    = 0.20;  % m/s, peak speed of straight vertical moves (gentle set-down)
P.gripDwell  = 0.30;  % s, vacuum build-up / release time
P.settleTol  = 0.002; % rad, joints must be this close before vacuum on/off
P.yawErrDeg  = 10;    % incoming twist range +-
P.latErr     = 0.005; % incoming sideways offset range +- (m)
P.seed       = 1;

%% 4. Targets (manual 4.5)
P.targetCycle = 8.0; P.targetPosMm = 0.5; P.targetAngDeg = 0.5;

%% 5. Experiments (manual 9.1). Change ONE thing at a time from the medium-speed default.
P.experiment = experiment;
switch experiment
    case 'E1_baseline', P.vJointMax = 1.5; P.vLinear = 0.10;  % manual's slow reference speeds
    case 'E2_medium'                               % DEFAULT: medium speed (base values above)
    case 'E2_fast',    P.vJointMax = 3.0; P.vLinear = 0.25;
    case 'E3_twist0',  P.yawErrDeg = 0;
    case 'E3_twist20', P.yawErrDeg = 20;
    case 'E3_twist30', P.yawErrDeg = 30;
    case 'E4a_gap3',   P.gap = 0.003;
    case 'E4b_glassX50', P.glassXY = P.glassXY + [0.05 0];
    otherwise
        error('ur5e_params:experiment', 'Unknown experiment ''%s''.', experiment);
end
P.experimentList = {'E1_baseline','E2_medium','E2_fast','E3_twist0','E3_twist20', ...
                    'E3_twist30','E4a_gap3','E4b_glassX50'};
end
