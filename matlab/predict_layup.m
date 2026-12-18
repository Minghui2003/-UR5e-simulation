function R = predict_layup(P, twistsDeg)
%PREDICT_LAYUP  Event model of the whole 12-cell layup (robot plan + conveyor feed).
%   R = predict_layup(P) uses twist 0 for every cell; predict_layup(P, twists) uses the given
%   twists (deg). R has fields robotCycle (pure motion time per cell), cycle (time between
%   placements incl. waiting for the conveyor), wait, tPlace, total, segs (cell 1 plan).
C = place_positions(P); N = size(C, 1);
if nargin < 2, twistsDeg = zeros(1, N); end
tFeed = (P.pickXY(1) - P.spawnX) / P.beltSpeed;      % belt travel spawn -> photo-eye stop
q = P.qHome; t = 0; tReady = tFeed;                  % first cell spawns at t = 0
R.robotCycle = zeros(1, N); R.cycle = zeros(1, N); R.wait = zeros(1, N); R.tPlace = zeros(1, N);
for n = 1:N
    S = plan_cycle(n, P.pickXY, twistsDeg(n) * pi/180, q, P);
    R.wait(n) = max(0, tReady - t);
    t = max(t, tReady);
    d = [S.dur];
    iPicked = find(strcmp({S.label}, 'lift'));       % PICKED is sent when the lift starts
    tPicked = t + sum(d(1:iPicked - 1));
    iPlace = find(strcmp({S.label}, 'vacuum off'));
    R.tPlace(n) = t + sum(d(1:iPlace));
    R.robotCycle(n) = sum(d);
    t = t + sum(d);
    tReady = tPicked + tFeed;                        % next cell fed after PICKED
    q = S(end).qB;
    if n == 1, R.segs = S; end
end
R.cycle = diff([0 R.tPlace]);
R.total = R.tPlace(end);
end
