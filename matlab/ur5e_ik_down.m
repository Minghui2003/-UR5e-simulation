function q = ur5e_ik_down(T, qPrev, P)
%UR5E_IK_DOWN  Simplified IK when the suction pad points straight down (tool z = -Z).
%   q = ur5e_ik_down(T_tcp, qPrev, P). Branch used everywhere in this project:
%   shoulder s1 = +1, elbow up, q5 = -90 deg (so the wrist singularity q5 = 0 never occurs).
%   The arm reduces to: base angle q1 -> planar 2-link arm (q2, q3) -> q4 keeps the pad
%   vertical -> q6 sets the cell yaw. Result unwrapped to stay close to qPrev.
d = P.d; a = P.a;
x = T(1, 4); y = T(2, 4); z = T(3, 4);
yaw = atan2(T(2, 1), T(1, 1));
fx = x; fy = y; fz = z + P.toolLen;                 % flange is toolLen above the pad
r = hypot(fx, fy);
if r <= abs(d(4)), error('ur5e_ik_down:reach', 'Target inside the shoulder cylinder.'); end
q1 = atan2(fy, fx) + acos(d(4) / r) + pi/2;         % base (corrects shoulder offset d4)
q5 = -pi/2;                                         % wrist 2 fixed
X = fx * cos(q1) + fy * sin(q1) + d(5);             % planar target, horizontal
Z = fz + d(6) - d(1);                               % planar target, vertical
c3 = (X^2 + Z^2 - a(2)^2 - a(3)^2) / (2 * a(2) * a(3));
if abs(c3) > 1, error('ur5e_ik_down:reach', 'Pose out of reach (cos q3 = %.3f).', c3); end
q3 = acos(c3);                                      % elbow up
q2 = atan2(Z, X) - atan2(a(3) * sin(q3), a(2) + a(3) * cos(q3));
q4 = -pi/2 - q2 - q3;                               % keeps the pad vertical
q6 = q1 - yaw + pi/2;                               % cell yaw
q = [q1 q2 q3 q4 q5 q6];
if nargin > 1 && ~isempty(qPrev)
    q = qPrev(:)' + wrap_angle(q - qPrev(:)');      % move the short way
else
    q = wrap_angle(q);
end
end
