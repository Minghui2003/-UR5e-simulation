function r = wb_robot_get_device(a1)
%Test-only bridge version of the Webots MATLAB API function (see bridge.py).
r = wbrpc('wb_robot_get_device', a1);
end
