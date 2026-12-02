function r = wb_supervisor_simulation_quit(a1)
%Test-only bridge version of the Webots MATLAB API function (see bridge.py).
r = wbrpc('wb_supervisor_simulation_quit', a1);
end
