function r = wb_position_sensor_enable(a1, a2)
%Test-only bridge version of the Webots MATLAB API function (see bridge.py).
r = wbrpc('wb_position_sensor_enable', a1, a2);
end
