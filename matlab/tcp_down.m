function T = tcp_down(x, y, z, yaw)
%TCP_DOWN  TCP pose with the pad pointing straight down: R = Rz(yaw) * Rx(180 deg).
%   roll = 180 deg, pitch = 0, yaw = yaw (manual 4.4).
c = cos(yaw); s = sin(yaw);
T = [c  s  0 x;
     s -c  0 y;
     0  0 -1 z;
     0  0  0 1];
end
