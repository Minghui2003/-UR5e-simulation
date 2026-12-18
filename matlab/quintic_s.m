function [s, ds] = quintic_s(tau)
%QUINTIC_S  Quintic time scaling s = 10 tau^3 - 15 tau^4 + 6 tau^5, tau in [0,1].
%   Zero velocity and acceleration at both ends. Peak ds/dtau = 1.875,
%   so a move of size D at peak speed v takes T = 1.875 * D / v.
tau = min(max(tau, 0), 1);
s  = 10*tau.^3 - 15*tau.^4 + 6*tau.^5;
ds = 30*tau.^2 - 60*tau.^3 + 30*tau.^4;
end
