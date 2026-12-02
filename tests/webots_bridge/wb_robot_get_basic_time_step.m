function r = wb_robot_get_basic_time_step()
%Test-only bridge version of the Webots MATLAB API function (see bridge.py).
r = wbrpc('wb_robot_get_basic_time_step');
end
