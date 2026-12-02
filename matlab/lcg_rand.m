function u = lcg_rand(seed, n)
%LCG_RAND  n uniform numbers in (0,1) from the Park-Miller "minimal standard" generator.
%   Used instead of rand so MATLAB and Octave produce exactly the same incoming cells
%   (twist and sideways offset) for the same seed. All products stay below 2^53, so the
%   arithmetic is exact in double precision on every platform.
m = 2^31 - 1; x = mod(seed * 48271 + 1, m);
u = zeros(1, n);
for k = 1:n
    x = mod(16807 * x, m);
    u(k) = x / m;
end
end
