function k = col_of(cols, name)
%COL_OF  Index of a named column of results.csv.
k = find(strcmp(cols, name));
if isempty(k), error('col_of:missing', 'Column %s not in results.csv', name); end
end
