function s = lay_err_text(err)
%LAY_ERR_TEXT  Error message plus the call stack as plain text (MATLAB and Octave).
s = err.message;
try
    if ~isempty(err.identifier), s = sprintf('%s [%s]', s, err.identifier); end
catch
end
for k = 1:numel(err.stack)
    s = sprintf('%s\n    at %s line %d', s, err.stack(k).name, err.stack(k).line);
end
end
