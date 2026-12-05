function x = to_public_(v)
% TO_PUBLIC_ A value in the internal JSON form as MATLAB returns it: an
%   object as a scalar struct (keys made valid field names with
%   matlab.lang.makeValidName, and unique), an array as a column cell
%   array; strings, numbers, logicals, and null ([]) are kept.
if isstruct(v)
    f = matlab.lang.makeUniqueStrings(matlab.lang.makeValidName(v.k));
    x = struct();
    for j = 1:numel(f)
        x.(f{j}) = to_public_(v.v{j});
    end
elseif iscell(v)
    x = cell(numel(v), 1);
    for j = 1:numel(v)
        x{j} = to_public_(v{j});
    end
else
    x = v;
end
end
