function T = webots_proto_fk(q, toolSlot)
%WEBOTS_PROTO_FK  FK of the Webots R2025a UR5e PROTO, built from its own HingeJoint
%   anchors, axes and Solid rotations (projects/robots/universal_robots/protos/UR5e.proto),
%   NOT from the D-H table. Frame: the UR5e node frame -> toolSlot frame (default) or,
%   with toolSlot = false, the same point with the D-H flange axes (toolSlot * Rx(-90 deg)).
%   Used by main_01 to prove which D-H table and base yaw match the simulated robot.
if nargin < 2, toolSlot = true; end
Ry90 = axang([0 1 0], 1.570796);
chain = { [0 0 1], [0 0 0.163],       eye(3);
          [0 1 0], [0 0.138 0],       Ry90;
          [0 1 0], [0 -0.131 0.425],  eye(3);
          [0 1 0], [0 0 0.392],       Ry90;
          [0 0 1], [0 0.127 0],       eye(3);
          [0 1 0], [0 0 0.1],         eye(3) };
T = eye(4);
for i = 1:6
    T = T * [axang(chain{i,1}, q(i)) * chain{i,3}, chain{i,2}'; 0 0 0 1];
end
T = T * [eye(3) [0; 0.1; 0]; 0 0 0 1];              % Pose holding toolSlot
if ~toolSlot
    T(1:3, 1:3) = T(1:3, 1:3) * axang([1 0 0], -pi/2);
end
end

function R = axang(v, t)
v = v(:) / norm(v); K = [0 -v(3) v(2); v(3) 0 -v(1); -v(2) v(1) 0];
R = eye(3) + sin(t) * K + (1 - cos(t)) * (K * K);
end
