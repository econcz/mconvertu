function cls = split_(a)
% SPLIT_ Split a top-level array (internal JSON form) as Python's cconv()
%   does: an element with a "metadata" or "sources" key belongs to the
%   metadata, any other object is a record. The regular expressions of the
%   records are translated for MATLAB (private/py2mat_.m) once; a record
%   without a non-empty string "regex", or whose regex does not translate
%   or compile, gets '' and is never matched.
isobj = cellfun(@isstruct, a);
ismeta = false(size(a));
for j = find(isobj)
    ismeta(j) = any(strcmp(a{j}.k, 'metadata')) || ...
                any(strcmp(a{j}.k, 'sources'));
end
cls.meta = a(isobj & ismeta);
cls.records = a(isobj & ~ismeta);
cls.rx = cell(size(cls.records));
cls.alphabet = cell(size(cls.records));
for j = 1:numel(cls.records)
    r = cls.records{j};
    p = r.v(strcmp(r.k, 'regex'));
    q = '';
    if ~isempty(p) && ischar(p{1}) && ~isempty(p{1})
        try
            [q, cls.alphabet{j}] = py2mat_(p{1});
            if ~isempty(cls.alphabet{j}) && ~is_octave_()
                q = java.util.regex.Pattern.compile(['(?dUiu)' q]);
            else
                regexp('', q, 'once', 'ignorecase', 'dotexceptnewline');
            end
        catch
            q = '';
        end
    end
    cls.rx{j} = q;
end
end
% an extra line to even the total number
