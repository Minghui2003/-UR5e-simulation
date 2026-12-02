function r = wbrpc(f, varargin)
%WBRPC  Test-only: send one Webots API call to bridge.py and return its answer.
%   On the first call it starts the bridge (env WBRPC_CMD) with popen2; calls are JSON lines
%   on the bridge's stdin, answers are lines starting with '@@' on its stdout.
global WBRPC
if isempty(WBRPC)
    [WBRPC.in, WBRPC.out, WBRPC.pid] = popen2('sh', {'-c', getenv('WBRPC_CMD')});
end
fputs(WBRPC.in, [jsonencode(struct('f', f, 'a', {varargin})) char(10)]);
fflush(WBRPC.in);
t0 = tic;
while true
    line = fgetl(WBRPC.out);
    if ischar(line)
        if numel(line) > 2 && strcmp(line(1:2), '@@'), break; end
        fprintf('[bridge] %s\n', line);
    else
        fclear(WBRPC.out);
        if toc(t0) > 120, error('wbrpc:timeout', 'No answer from the Webots bridge for %s', f); end
    end
end
m = jsondecode(line(3:end));
if isfield(m, 'e'), error('wbrpc:remote', '%s', m.e); end
r = m.r;
if isnumeric(r), r = r(:)'; end
end
