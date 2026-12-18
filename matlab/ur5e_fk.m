function [T, Ts] = ur5e_fk(q, P, toFlange)
%UR5E_FK  Forward kinematics, D-H base frame -> TCP (suction-pad face).
%   T = ur5e_fk(q, P)        q: 6 joint angles (rad), P from ur5e_params
%   T = ur5e_fk(q, P, true)  base -> flange (no tool)
%   [T, Ts] also returns Ts(:,:,i) = base -> frame i (for plots).
if nargin < 3, toFlange = false; end
T = eye(4); Ts = zeros(4, 4, 6);
for i = 1:6
    T = T * dh_A(q(i), P.d(i), P.a(i), P.alpha(i));
    Ts(:, :, i) = T;
end
if ~toFlange
    T = T * [eye(3) [0; 0; P.toolLen]; 0 0 0 1];
end
end
