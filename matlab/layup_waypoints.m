function W = layup_waypoints(n, cellXY, cellYaw, P)
%LAYUP_WAYPOINTS  The 6 TCP poses of one layup cycle for cell n (manual 5.5).
%   W = layup_waypoints(n, [x y], yaw, P): cellXY/cellYaw = where the cell lies on the belt
%   (defaults: nominal pick point, twist 0). W is a struct array with fields
%   name, motion ('joint' or 'linear') and T (4x4 TCP pose in the D-H base frame).
if nargin < 2 || isempty(cellXY), cellXY = P.pickXY; end
if nargin < 3 || isempty(cellYaw), cellYaw = 0; end
C = place_positions(P);
zPick  = P.beltTopZ + P.cellT/2 + P.padAboveCell;            % TCP on the cell top face
zPlace = P.glassTopZ + P.cellT/2 + P.padAboveCell;
psi = P.placeYawDeg * pi/180;
xp = C(n, 4); yp = C(n, 5);
names   = {'pre-pick','pick','lift','pre-place','place','retract'};
motions = {'joint','linear','linear','joint','linear','linear'};
poses = {tcp_down(cellXY(1), cellXY(2), zPick + P.approach, cellYaw), ...
         tcp_down(cellXY(1), cellXY(2), zPick, cellYaw), ...
         tcp_down(cellXY(1), cellXY(2), zPick + P.lift, cellYaw), ...
         tcp_down(xp, yp, zPlace + P.hover, psi), ...
         tcp_down(xp, yp, zPlace, psi), ...
         tcp_down(xp, yp, zPlace + P.hover, psi)};
W = struct('name', names, 'motion', motions, 'T', poses);
end
