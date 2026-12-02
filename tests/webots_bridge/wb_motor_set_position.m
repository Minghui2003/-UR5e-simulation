function r = wb_motor_set_position(a1, a2)
%Test-only bridge version of the Webots MATLAB API function (see bridge.py).
r = wbrpc('wb_motor_set_position', a1, a2);
end
