function v = json_read_(txt)
% JSON_READ_ Parse JSON text (a char row vector) into the internal form.
%   An object becomes a struct with the fields k (keys, in order; a
%   repeated key keeps its first place and its last value, as in Python)
%   and v (values), an array a cell row, a string a char row, a number a
%   double, true and false a logical, and null []. NaN, Infinity, and
%   -Infinity, which Python's json module reads by default, are not JSON:
%   such a value is an error ('NaN is not valid JSON', with the token as
%   written). Errors have the identifier 'convertu:json'. In Octave, TXT
%   is valid UTF-8, and the positions in the messages count code points,
%   not bytes; MATLAB counts UTF-16 code units, so a character above
%   U+FFFF counts once in Octave and twice in MATLAB (in "U+1F600" x, with
%   the emoji itself between the quotes, x is at position 5 in Octave and
%   6 in MATLAB).
pat = ['"[^"\\]*(?:\\.[^"\\]*)*"' ...
       '|-?(?:0|[1-9]\d*)(?:\.\d+)?(?:[eE][+-]?\d+)?' ...
       '|true|false|null|NaN|-?Infinity|[\[\]{}:,]'];
[tok, st, en] = regexp(txt, pat, 'match', 'start', 'end');
n = numel(txt);
d = zeros(1, n + 1);
d(st) = 1;
d(en + 1) = d(en + 1) - 1;
gap = find(cumsum(d(1:n)) == 0 & ~ismember(txt, [' ' char([9 10 13])]), 1);
if is_octave_()
    % the positions of characters, not of bytes (a character begins at a
    % byte that is not 10xxxxxx)
    pos = cumsum(txt < 128 | txt > 191);
    st = pos(st);
    gap = pos(gap);
end
if ~isempty(gap)
    bad_(sprintf('unexpected character at position %d', gap));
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
oct = is_octave_();
done = false(1, numel(esc));                   % the second of a pair
for j = 1:numel(esc)
    if done(j)
        out{2 * j} = '';
        continue
    end
    e = esc{j}{1};
    switch e(1)
        case 'u'
            c = hex2dec(e(2:5));
            if ~oct
                c = char(c);                       % UTF-16, as MATLAB
            else
                % UTF-8, as Octave: a surrogate pair (😀, with
                % nothing between) is one code point; a lone surrogate is
                % kept as its three bytes, which cannot be written back
                if c >= 55296 && c <= 56319 && j < numel(esc) && ...
                   isempty(parts{j + 1}) && esc{j + 1}{1}(1) == 'u'
                    d = hex2dec(esc{j + 1}{1}(2:5));
                    if d >= 56320 && d <= 57343
                        c = (c - 55296) * 1024 + (d - 56320) + 65536;
                        done(j + 1) = true;
                    end
                end
                c = chr_(c);
            end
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
