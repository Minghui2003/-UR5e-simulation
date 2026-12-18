function q = seg_eval(S, t, qPrev, P)
%SEG_EVAL  Joint command of segment S at time t (s) since the segment started.
%   Joint moves interpolate joint angles; linear moves interpolate the TCP position along a
%   straight line and solve ur5e_ik_down at every call (every 16 ms in Webots).
s = quintic_s(t / S.dur);
switch S.type
    case 'joint'
        q = S.qA + s * (S.qB - S.qA);
    case 'linear'
        T = S.TB;
        T(1:3, 4) = S.TA(1:3, 4) + s * (S.TB(1:3, 4) - S.TA(1:3, 4));
        if s >= 1
            q = S.qB;
        else
            q = ur5e_ik_down(T, qPrev, P);
        end
    otherwise
        q = S.qB;
end
end
