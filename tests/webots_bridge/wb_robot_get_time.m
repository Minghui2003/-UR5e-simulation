function r = wb_robot_get_time()
%Test-only bridge version of the Webots MATLAB API function (see bridge.py).
r = wbrpc('wb_robot_get_time');
end
