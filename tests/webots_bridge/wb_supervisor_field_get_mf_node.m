function r = wb_supervisor_field_get_mf_node(a1, a2)
%Test-only bridge version of the Webots MATLAB API function (see bridge.py).
r = wbrpc('wb_supervisor_field_get_mf_node', a1, a2);
end
