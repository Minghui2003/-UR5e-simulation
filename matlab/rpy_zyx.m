function rpy = rpy_zyx(R)
%RPY_ZYX  [roll pitch yaw] (rad) of R = Rz(yaw) Ry(pitch) Rx(roll)  (manual 3.3).
rpy = [atan2(R(3,2), R(3,3)), atan2(-R(3,1), hypot(R(1,1), R(2,1))), atan2(R(2,1), R(1,1))];
end
