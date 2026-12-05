function s = json_write_(v)
% JSON_WRITE_ JSON text of a value in the internal form, as Python's
%   json.dump(..., ensure_ascii=False, indent=2) writes it: two-space
%   indentation, "," after every item but the last, ": " after keys,
%   non-ASCII characters as they are, and no final newline. An integer
%   number below 2^53 is written without a decimal point, any other number
%   in the shortest form that reads back the same. NaN, Inf, and -Inf are
%   not JSON and are an error (convertu:error), as in Python's json.dumps
%   with allow_nan=False.
s = enc_(v, '');
end

function s = enc_(v, ind)
nl = char(10);
if isstruct(v)                                     % object
    if isempty(v.k)
        s = '{}';
        return
    end
    in2 = [ind '  '];
    items = cell(1, numel(v.k));
    for j = 1:numel(v.k)
        items{j} = [in2 str_(v.k{j}) ': ' enc_(v.v{j}, in2)];
    end
    s = ['{' nl strjoin(items, [',' nl]) nl ind '}'];
elseif iscell(v)                                   % array
    if isempty(v)
        s = '[]';
        return
    end
    in2 = [ind '  '];
    items = cell(1, numel(v));
    for j = 1:numel(v)
        items{j} = [in2 enc_(v{j}, in2)];
    end
    s = ['[' nl strjoin(items, [',' nl]) nl ind ']'];
elseif ischar(v)
    s = str_(v);
elseif islogical(v)
    if v
        s = 'true';
    else
        s = 'false';
    end
elseif isempty(v)
    s = 'null';
else
    s = num_(v);
end
end

function s = num_(x)
if ~isfinite(x)
    error('convertu:error', 'NaN and Infinity are not valid JSON');
elseif x == fix(x) && abs(x) < 2^53
    s = sprintf('%d', x);
else
    for p = 1:17
        s = sprintf('%.*g', p, x);
        if str2double(s) == x
            break
        end
    end
end
end

function s = str_(s)
s = strrep(strrep(s, '\', '\\'), '"', '\"');
if any(s < 32)
    out = cell(1, numel(s));
    for j = 1:numel(s)
        c = s(j);
        if c >= 32
            out{j} = c;
        else
            switch double(c)
                case 8
                    out{j} = '\b';
                case 9
                    out{j} = '\t';
                case 10
                    out{j} = '\n';
                case 12
                    out{j} = '\f';
                case 13
                    out{j} = '\r';
                otherwise
                    out{j} = sprintf('\\u%04x', double(c));
            end
        end
    end
    s = [out{:}];
end
s = ['"' s '"'];
end
% an extra line to even the total number
