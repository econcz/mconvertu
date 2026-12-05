function v = json_read_(txt)
% JSON_READ_ Parse JSON text (a char row vector) into the internal form.
%   An object becomes a struct with the fields k (keys, in order; a
%   repeated key keeps its first place and its last value, as in Python)
%   and v (values), an array a cell row, a string a char row, a number a
%   double, true and false a logical, and null []. NaN, Infinity, and
%   -Infinity, which Python's json module reads by default, are not JSON:
%   such a value is an error ('NaN is not valid JSON', with the token as
%   written). Errors have the identifier 'convertu:json'.
pat = ['"[^"\\]*(?:\\.[^"\\]*)*"' ...
       '|-?(?:0|[1-9]\d*)(?:\.\d+)?(?:[eE][+-]?\d+)?' ...
       '|true|false|null|NaN|-?Infinity|[\[\]{}:,]'];
[tok, st, en] = regexp(txt, pat, 'match', 'start', 'end');
n = numel(txt);
d = zeros(1, n + 1);
d(st) = 1;
d(en + 1) = d(en + 1) - 1;
gap = cumsum(d(1:n)) == 0 & ~ismember(txt, [' ' char([9 10 13])]);
if any(gap)
    bad_(sprintf('unexpected character at position %d', find(gap, 1)));
end
m = numel(tok);
if m == 0
    bad_('no value');
end
i = 1;
v = value_();
if i <= m
    bad_(sprintf('extra data at position %d', st(i)));
end

    function x = value_()
        if i > m
            bad_('unexpected end of data');
        end
        t = tok{i};
        i = i + 1;
        switch t(1)
            case '{'
                x = struct('k', {{}}, 'v', {{}});
                if next_('}')
                    return
                end
                while true
                    if i > m || tok{i}(1) ~= '"'
                        bad_(at_('a key'));
                    end
                    key = str_(tok{i});
                    i = i + 1;
                    expect_(':');
                    val = value_();
                    j = find(strcmp(x.k, key), 1);
                    if isempty(j)
                        x.k{end + 1} = key;
                        x.v{end + 1} = val;
                    else
                        x.v{j} = val;
                    end
                    if next_('}')
                        return
                    end
                    expect_(',');
                end
            case '['
                x = {};
                if next_(']')
                    return
                end
                while true
                    x{end + 1} = value_();          %#ok<AGROW>
                    if next_(']')
                        return
                    end
                    expect_(',');
                end
            case '"'
                x = str_(t);
            case 't'
                x = true;
            case 'f'
                x = false;
            case 'n'
                x = [];
            case {']', '}', ':', ','}
                bad_(sprintf('unexpected "%s" at position %d', t, ...
                             st(i - 1)));
            otherwise
                if strcmp(t, 'NaN') || t(end) == 'y'
                    % NaN, Infinity, or -Infinity, as written
                    bad_([t ' is not valid JSON']);
                end
                x = sscanf(t, '%f');
        end
    end

    function ok = next_(c)
        ok = i <= m && numel(tok{i}) == 1 && tok{i} == c;
        if ok
            i = i + 1;
        end
    end

    function expect_(c)
        if ~next_(c)
            bad_(at_(['"' c '"']));
        end
    end

    function s = at_(what)
        if i > m
            s = ['expected ' what ' at the end of data'];
        else
            s = sprintf('expected %s at position %d', what, st(i));
        end
    end
end

function s = str_(t)
% a JSON string token -> char
s = t(2:end - 1);
if any(s < 32)
    bad_('invalid control character in a string');
end
if ~any(s == '\')
    return
end
[parts, esc] = regexp(s, '\\(u[0-9a-fA-F]{4}|["\\/bfnrt])', ...
                      'split', 'tokens');
if any(cellfun(@(x) any(x == '\'), parts))
    bad_('invalid \escape in a string');
end
out = cell(1, 2 * numel(parts) - 1);
out(1:2:end) = parts;
for j = 1:numel(esc)
    e = esc{j}{1};
    switch e(1)
        case 'u'
            c = char(hex2dec(e(2:5)));
        case 'b'
            c = char(8);
        case 'f'
            c = char(12);
        case 'n'
            c = char(10);
        case 'r'
            c = char(13);
        case 't'
            c = char(9);
        otherwise
            c = e;
    end
    out{2 * j} = c;
end
s = [out{:}];
end

function bad_(msg)
error('convertu:json', '%s', msg);
end
% an extra line to even the total number
