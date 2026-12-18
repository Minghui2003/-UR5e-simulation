function s = pass_fail(ok, failId)
%PASS_FAIL  'PASS' or 'FAIL'; with a second argument, a FAIL also throws an error.
if ok
    s = 'PASS';
else
    s = 'FAIL';
    if nargin > 1, error(failId, 'Check failed.'); end
end
end
