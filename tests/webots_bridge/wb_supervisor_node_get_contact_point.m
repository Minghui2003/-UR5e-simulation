function r = wb_supervisor_node_get_contact_point(a1, a2)
%Test-only bridge version of the Webots MATLAB API function (see bridge.py).
r = wbrpc('wb_supervisor_node_get_contact_point', a1, a2);
end
