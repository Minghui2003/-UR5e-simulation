function S = plan_cycle(n, cellXY, cellYaw, qStart, P)
%PLAN_CYCLE  Motion plan of one layup cycle: the same plan is used by main_03 (prediction)
%   and by the Webots controller (execution), so predicted and measured cycle times compare
%   like with like.
%   S = plan_cycle(n, [x y], yaw, qStart, P) -> struct array of segments with fields
%     label, type ('joint' | 'linear' | 'dwell'), dur (s), qA, qB (joint angles, rad),
%     TA, TB (TCP poses for linear moves), vacuum ('on' | 'off' | '').
%   Joint moves: quintic, T = 1.875 * max|dq| / vJointMax.
%   Linear moves: straight vertical, quintic along the line, T = 1.875 * |dz| / vLinear.
W = layup_waypoints(n, cellXY, cellYaw, P);
S = struct('label', {}, 'type', {}, 'dur', {}, 'qA', {}, 'qB', {}, 'TA', {}, 'TB', {}, 'vacuum', {});
q = qStart(:)';
for k = 1:numel(W)
    qB = ur5e_ik_down(W(k).T, q, P);
    if strcmp(W(k).motion, 'joint')
        dur = max(1.875 * max(abs(qB - q)) / P.vJointMax, 0.25);
        S(end+1) = seg(W(k).name, 'joint', dur, q, qB, ur5e_fk(q, P), W(k).T, ''); %#ok<AGROW>
    else
        TA = ur5e_fk(q, P);
        dz = abs(W(k).T(3, 4) - TA(3, 4));
        dur = max(1.875 * dz / P.vLinear, 0.25);
        S(end+1) = seg(W(k).name, 'linear', dur, q, qB, TA, W(k).T, ''); %#ok<AGROW>
    end
    q = qB;
    if strcmp(W(k).name, 'pick')
        S(end+1) = seg('vacuum on', 'dwell', P.gripDwell, q, q, W(k).T, W(k).T, 'on'); %#ok<AGROW>
    elseif strcmp(W(k).name, 'place')
        S(end+1) = seg('vacuum off', 'dwell', P.gripDwell, q, q, W(k).T, W(k).T, 'off'); %#ok<AGROW>
    end
end
end

function s = seg(label, type, dur, qA, qB, TA, TB, vac)
s = struct('label', label, 'type', type, 'dur', dur, 'qA', qA, 'qB', qB, ...
           'TA', TA, 'TB', TB, 'vacuum', vac);
end
