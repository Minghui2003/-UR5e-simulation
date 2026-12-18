function tf = plots_enabled()
%PLOTS_ENABLED  False when UR5E_NO_PLOTS is set (automatic tests without a display).
tf = isempty(getenv('UR5E_NO_PLOTS'));
end
