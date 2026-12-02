function r = wb_supervisor_export_image(a1, a2)
%Test-only bridge version of the Webots MATLAB API function (see bridge.py).
r = wbrpc('wb_supervisor_export_image', a1, a2);
end
