function Q = ur5e_ik(T_tcp, P)
%UR5E_IK  General analytical inverse kinematics of the UR5e (up to 8 solutions).
%   Q = ur5e_ik(T_tcp, P) returns an n-by-6 matrix, one solution per row, in radians,
%   wrapped to [-pi, pi). Empty if the pose is out of reach.
%   Branches: shoulder s1 = +-1, wrist s5 = +-1, elbow s3 = +-1 (manual Appendix B).
T = T_tcp / [eye(3) [0; 0; P.toolLen]; 0 0 0 1];   % TCP -> flange
d = P.d; a = P.a; al = P.alpha;
Q = zeros(0, 6);
p = T(1:3, 4); z6 = T(1:3, 3);
p5 = p - d(6) * z6;                                 % wrist point (origin of frame 5)
r = hypot(p5(1), p5(2));
if r < abs(d(4)), return; end                       % inside the shoulder-offset cylinder
for s1 = [1 -1]
    t1 = atan2(p5(2), p5(1)) + s1 * acos(d(4) / r) + pi/2;
    c5 = (p(1) * sin(t1) - p(2) * cos(t1) - d(4)) / d(6);
    if abs(c5) > 1 + 1e-12, continue; end
    c5 = max(-1, min(1, c5));
    for s5 = [1 -1]
        t5 = s5 * acos(c5);
        if abs(sin(t5)) < 1e-6
            t6 = 0;                                 % wrist singularity: q6 free
        else
            X = T(1:3, 1); Y = T(1:3, 2);
            t6 = atan2((-Y(1) * sin(t1) + Y(2) * cos(t1)) / sin(t5), ...
                       ( X(1) * sin(t1) - X(2) * cos(t1)) / sin(t5));
        end
        A1 = dh_A(t1, d(1), a(1), al(1));
        A5 = dh_A(t5, d(5), a(5), al(5));
        A6 = dh_A(t6, d(6), a(6), al(6));
        T14 = (A1 \ T) / (A5 * A6);                 % planar 3R part (joints 2,3,4)
        x = T14(1, 4); y = T14(2, 4);
        c3 = (x^2 + y^2 - a(2)^2 - a(3)^2) / (2 * a(2) * a(3));
        if abs(c3) > 1 + 1e-12, continue; end
        c3 = max(-1, min(1, c3));
        for s3 = [1 -1]
            t3 = s3 * acos(c3);
            t2 = atan2(y, x) - atan2(a(3) * sin(t3), a(2) + a(3) * cos(t3));
            T34 = (dh_A(t2, d(2), a(2), al(2)) * dh_A(t3, d(3), a(3), al(3))) \ T14;
            t4 = atan2(T34(2, 1), T34(1, 1));
            Q(end+1, :) = wrap_angle([t1 t2 t3 t4 t5 t6]); %#ok<AGROW>
        end
    end
end
end
