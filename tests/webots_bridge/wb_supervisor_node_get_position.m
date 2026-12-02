function r = wb_supervisor_node_get_position(a1)
%Test-only bridge version of the Webots MATLAB API function (see bridge.py).
r = wbrpc('wb_supervisor_node_get_position', a1);
end
