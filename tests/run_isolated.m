function out = run_isolated(name)
%RUN_ISOLATED  Run a script in its own workspace (the main_* scripts start with 'clear').
out = evalc(name);
end
