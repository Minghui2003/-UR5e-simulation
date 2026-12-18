%CHECK_KINEMATICS  Round-trip self-test: FK -> IK -> FK (no toolbox needed).
%   1000 random poses through the general 8-solution IK; every solution must reproduce the
%   pose and the original joint vector must be one of them. Then the cup-down IK on the
%   layup workspace. Prints PASS/FAIL and errors if anything fails.
fprintf('=== check_kinematics ===\n');
for set = {'nominal', 'webots'}
    P = ur5e_params(set{1});
    rand('seed', 3);                                 %#ok<RAND>
    worstFK = 0; worstQ = 0; nSol = 0; N = 1000;
    for k = 1:N
        q = (rand(1, 6) - 0.5) * 2 * pi;
        if abs(sin(q(5))) < 0.05, q(5) = q(5) + 0.2; end        % stay off the wrist singularity
        T = ur5e_fk(q, P);
        Q = ur5e_ik(T, P);
        nSol = nSol + size(Q, 1);
        for j = 1:size(Q, 1)
            worstFK = max(worstFK, max(max(abs(ur5e_fk(Q(j, :), P) - T))));
        end
        dq = min(max(abs(wrap_angle(Q - repmat(q, size(Q, 1), 1))), [], 2));
        worstQ = max(worstQ, dq);
    end
    fprintf('%-8s general IK: %d poses, %.2f solutions/pose, max FK(IK) error %.1e, original found (max %.1e rad) -> %s\n', ...
        set{1}, N, nSol / N, worstFK, worstQ, pass_fail(worstFK < 1e-9 && worstQ < 1e-6, 'check_kinematics:general'));
    % cup-down IK over the pick zone and the glass, twists -30..30 deg
    worst = 0; inGeneral = 0; elbow = [inf -inf];
    C = place_positions(P);
    pts = [repmat(P.pickXY, 1, 1); C(:, 4:5)];
    for i = 1:size(pts, 1)
        for yaw = (-30:10:120) * pi/180
            for z = [0.002 0.102 0.152]
                T = tcp_down(pts(i, 1), pts(i, 2), z, yaw);
                q = ur5e_ik_down(T, [], P);
                worst = max(worst, max(max(abs(ur5e_fk(q, P) - T))));
                Q = ur5e_ik(T, P);
                if min(max(abs(wrap_angle(Q - repmat(q, size(Q, 1), 1))), [], 2)) < 1e-9
                    inGeneral = inGeneral + 1;
                end
                elbow = [min(elbow(1), q(3)) max(elbow(2), q(3))];
            end
        end
    end
    total = size(pts, 1) * 16 * 3;
    fprintf('%-8s cup-down IK: %d poses, max FK(IK) error %.1e, %d/%d equal a general solution, elbow q3 %.1f..%.1f deg -> %s\n', ...
        set{1}, total, worst, inGeneral, total, elbow * 180/pi, pass_fail(worst < 1e-9 && inGeneral == total, 'check_kinematics:down'));
end

