function r = rotm_to_axang(R)
%ROTM_TO_AXANG  Rotation matrix -> Webots rotation [x y z angle] (no toolbox needed).
c = (trace(R) - 1) / 2; c = max(-1, min(1, c));
ang = acos(c);
if ang < 1e-9
    r = [0 0 1 0]; return
end
if pi - ang < 1e-6                                  % 180 deg: axis from R + I
    [~, k] = max(diag(R));
    v = (R(:, k) + (k == (1:3))') ; v = v / norm(v);
    r = [v' ang]; return
end
v = [R(3,2) - R(2,3); R(1,3) - R(3,1); R(2,1) - R(1,2)] / (2 * sin(ang));
r = [v' ang];
end
