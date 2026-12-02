function tf = lay_isnull(n)
%LAY_ISNULL  True if a Webots node/field reference is NULL (libpointer in MATLAB, [] or 0 in the mock).
if isempty(n)
    tf = true;
elseif isa(n, 'lib.pointer')
    tf = isNull(n);
elseif isnumeric(n)
    tf = all(n(:) == 0);
else
    tf = false;
end
end
