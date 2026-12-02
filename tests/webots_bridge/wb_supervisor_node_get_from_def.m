function r = wb_supervisor_node_get_from_def(a1)
%Test-only bridge version of the Webots MATLAB API function (see bridge.py).
r = wbrpc('wb_supervisor_node_get_from_def', a1);
end
