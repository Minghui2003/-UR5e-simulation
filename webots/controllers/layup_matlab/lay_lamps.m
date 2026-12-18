function lay_lamps(~, mode)
%LAY_LAMPS  Stack light on the control cabinet: 'run' green, 'wait' amber, 'fault' red,
%   'done' green + amber, 'off'. Uses the DEF LAMP_G/LAMP_A/LAMP_R appearances.
persistent F
if isempty(F)
    names = {'LAMP_R', 'LAMP_A', 'LAMP_G'};
    for k = 1:3
        n = wb_supervisor_node_get_from_def(names{k});
        if lay_isnull(n), F = {}; return; end
        F{k} = wb_supervisor_node_get_field(n, 'emissiveColor'); %#ok<AGROW>
    end
end
if isempty(F), return; end
on = {[1 0.1 0.1], [1 0.65 0], [0.1 1 0.2]}; off = [0 0 0];
switch mode
    case 'run',   s = [0 0 1];
    case 'wait',  s = [0 1 0];
    case 'fault', s = [1 0 0];
    case 'done',  s = [0 1 1];
    otherwise,    s = [0 0 0];
end
for k = 1:3
    if s(k), c = on{k}; else, c = off; end
    wb_supervisor_field_set_sf_color(F{k}, c);
end
end
