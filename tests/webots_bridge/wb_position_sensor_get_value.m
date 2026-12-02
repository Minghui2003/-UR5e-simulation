function r = wb_position_sensor_get_value(a1)
%Test-only bridge version of the Webots MATLAB API function (see bridge.py).
r = wbrpc('wb_position_sensor_get_value', a1);
end
