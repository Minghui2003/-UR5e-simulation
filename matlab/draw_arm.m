function draw_arm(q, P, colour)
%DRAW_ARM  Stick drawing of the UR5e in the current axes (no toolbox needed).
[T, Ts] = ur5e_fk(q, P);
pts = [0 0 0; squeeze(Ts(1:3, 4, :))'; T(1:3, 4)'];
plot3(pts(:, 1), pts(:, 2), pts(:, 3), '-o', 'Color', colour, 'LineWidth', 2, 'MarkerSize', 3);
hold on;
end
