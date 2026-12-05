function q = py2mat_(p)
% PY2MAT_ Translate a Python `re` pattern into a MATLAB REGEXP pattern.
%   Q = PY2MAT_(P) rewrites the constructs that MATLAB reads differently:
%   - \xhh (exactly two hex digits; MATLAB would also read \xe9c as one
%     code), \uhhhh, \Uhhhhhhhh, and \N{name} -> \x{...};
%   - \b and \B (word boundaries; \b is a backspace in MATLAB and inside a
%     Python character class) -> lookarounds, and \A and \Z -> ^ and $;
%   - \w, \W, \s, and \S -> classes with the characters that Python counts
%     and MATLAB does not (digits and letters of category No and Nl such
%     as superscripts and fractions, letters new in Unicode 16;
%     U+001C-U+001F); inside a character class only \w and \s are
%     extended;
%   - \< and \> (word boundaries in MATLAB, literal in Python) -> < and >;
%   - (?P<name>...), (?P=name), and (?#...) -> (?<name>...), \k<name>, and
%     nothing.
%   A pattern that Python rejects is rejected (an error is thrown):
%   unknown escapes of ASCII letters, \p{...}, and (?@...) and (??...),
%   which MATLAB would run as code.
W = ['\w' ...
     '\x{b2}-\x{b3}\x{b9}\x{bc}-\x{be}\x{9f4}-\x{9f9}\x{b72}-\x{b77}' ...
     '\x{bf0}-\x{bf2}\x{c78}-\x{c7e}\x{d58}-\x{d5e}\x{d70}-\x{d78}' ...
     '\x{f2a}-\x{f33}\x{1369}-\x{137c}\x{16ee}-\x{16f0}' ...
     '\x{17f0}-\x{17f9}\x{19da}\x{1c89}-\x{1c8a}\x{2070}' ...
     '\x{2074}-\x{2079}\x{2080}-\x{2089}\x{2150}-\x{2182}' ...
     '\x{2185}-\x{2189}\x{2460}-\x{249b}\x{24ea}-\x{24ff}' ...
     '\x{2776}-\x{2793}\x{2cfd}\x{3007}\x{3021}-\x{3029}' ...
     '\x{3038}-\x{303a}\x{3192}-\x{3195}\x{3220}-\x{3229}' ...
     '\x{3248}-\x{324f}\x{3251}-\x{325f}\x{3280}-\x{3289}' ...
     '\x{32b1}-\x{32bf}\x{a6e6}-\x{a6ef}\x{a7cb}-\x{a7cd}' ...
     '\x{a7da}-\x{a7dc}\x{a830}-\x{a835}'];
S = '\s\x{1c}-\x{1f}';
w = ['[' W ']'];
n = numel(p);
out = cell(1, n);
k = 0;
i = 1;
cls = false;                                    % inside [...]
while i <= n
    c = p(i);
    if c == '\'
        if i == n
            bad_('a pattern cannot end with \');
        end
        d = p(i + 1);
        i = i + 2;
        switch d
            case 'x'
                [t, i] = hex_(p, i, 2, cls);
            case 'u'
                [t, i] = hex_(p, i, 4, cls);
            case 'U'
                [t, i] = hex_(p, i, 8, cls);
            case 'N'
                if i > n || p(i) ~= '{'
                    bad_('\N must be followed by {name}');
                end
                e = find(p(i:end) == '}', 1);
                if isempty(e)
                    bad_('unterminated \N{');
                end
                t = code_(name_(p(i + 1:i + e - 2)), cls);
                i = i + e;
            case 'b'
                if cls
                    t = '\x{8}';
                else
                    t = ['(?:(?<=' w ')(?!' w ')|(?<!' w ')(?=' w '))'];
                end
            case 'B'
                outside_(cls, d);
                t = ['(?:(?<=' w ')(?=' w ')|(?<!' w ')(?!' w '))'];
            case 'A'
                outside_(cls, d);
                t = '^';
            case 'Z'
                outside_(cls, d);
                t = '$';
            case 'w'
                t = pick_(cls, W, w);
            case 'W'
                t = pick_(cls, '\W', ['[^' W ']']);
            case 's'
                t = pick_(cls, S, ['[' S ']']);
            case 'S'
                t = pick_(cls, '\S', ['[^' S ']']);
            case {'d', 'D', 'n', 'r', 't', 'f', 'v', 'a'}
                t = ['\' d];
            case {'<', '>'}
                t = d;
            case {'0', '1', '2', '3', '4', '5', '6', '7', '8', '9'}
                % as Python: \0 and up to two more octal digits, or three
                % octal digits, is a character code; otherwise a back
                % reference of one or two digits (octal only inside [...])
                oct = @(j) j <= n && p(j) >= '0' && p(j) <= '7';
                if d == '0' || (cls && d <= '7')
                    j = i;
                    while j < i + 2 && oct(j)
                        j = j + 1;
                    end
                    t = code_(base2dec([d p(i:j - 1)], 8), cls);
                    i = j;
                elseif d <= '7' && oct(i) && oct(i + 1)
                    t = code_(base2dec(p(i - 1:i + 1), 8), cls);
                    i = i + 2;
                elseif cls
                    bad_(['bad escape \' d ' inside [...]']);
                else
                    t = ['\' d];
                    if i <= n && p(i) >= '0' && p(i) <= '9'
                        t = [t p(i)];                      %#ok<AGROW>
                        i = i + 1;
                    end
                end
            otherwise
                if (d >= 'a' && d <= 'z') || (d >= 'A' && d <= 'Z')
                    bad_(['bad escape \' d]);
                elseif d > 127
                    t = d;
                else
                    t = ['\' d];
                end
        end
    elseif cls
        i = i + 1;
        if c == ']'
            cls = false;
            t = ']';
        elseif c == '['
            t = '\[';
        else
            t = c;
        end
    elseif c == '['
        cls = true;
        t = '[';
        i = i + 1;
        if i <= n && p(i) == '^'
            t = '[^';
            i = i + 1;
        end
        if i <= n && p(i) == ']'
            t = [t '\]'];                       %#ok<AGROW>
            i = i + 1;
        end
    elseif c == '(' && i < n && p(i + 1) == '?'
        e = '';
        if i + 2 <= n
            e = p(i + 2);
        end
        if any(e == '@?')
            bad_('(?@ and (?? are not allowed');
        elseif e == 'P' && i + 3 <= n && p(i + 3) == '<'
            t = '(?<';
            i = i + 4;
        elseif e == 'P' && i + 3 <= n && p(i + 3) == '='
            r = find(p(i + 4:end) == ')', 1);
            if isempty(r)
                bad_('unterminated (?P=');
            end
            t = ['\k<' p(i + 4:i + 2 + r) '>'];
            i = i + 4 + r;
        elseif e == 'P'
            bad_('unknown extension (?P');
        elseif e == '#'
            r = find(p(i + 3:end) == ')', 1);
            if isempty(r)
                bad_('unterminated comment');
            end
            t = '';
            i = i + 3 + r;
        else
            t = '(?';
            i = i + 2;
        end
    else
        t = c;
        i = i + 1;
    end
    k = k + 1;
    out{k} = t;
end
if cls
    bad_('unterminated character set');
end
q = [out{1:k}];
end

function [t, i] = hex_(p, i, m, cls)
% \x, \u, and \U: exactly m hex digits
h = p(i:min(i + m - 1, numel(p)));
if numel(h) < m || ~all(isstrprop(h, 'xdigit'))
    bad_(sprintf('\\x, \\u or \\U needs %d hex digits', m));
end
t = code_(hex2dec(h), cls);
i = i + m;
end

function t = code_(c, cls)
% a code point as a MATLAB escape (a surrogate pair above U+FFFF)
if c > 1114111 || (c >= 55296 && c <= 57343)
    bad_('bad character code');
elseif c <= 65535
    t = sprintf('\\x{%x}', c);
elseif cls
    bad_('a character above U+FFFF cannot be inside [...]');
else
    c = c - 65536;
    t = sprintf('(?:\\x{%x}\\x{%x})', 55296 + floor(c / 1024), ...
                56320 + mod(c, 1024));
end
end

function t = pick_(cls, inside, outside)
if cls
    t = inside;
else
    t = outside;
end
end

function outside_(cls, d)
if cls
    bad_(['bad escape \' d ' inside [...]']);
end
end

function c = name_(s)
% code point of a Unicode character name (as Python's unicodedata.lookup,
% case ignored): the table private/unicode_names.txt, else Java's
% Character.codePointOf() when MATLAB has Java
persistent M
if isempty(M)
    txt = fileread(fullfile(fileparts(mfilename('fullpath')), ...
                            'unicode_names.txt'));
    t = regexp(txt, '(?m)^([0-9A-F]+)\t([^\n]+)$', 'tokens');
    t = vertcat(t{:});
    M = containers.Map(upper(t(:, 2)), num2cell(hex2dec(t(:, 1))));
end
key = upper(strtrim(s));
if isKey(M, key)
    c = M(key);
    return
end
try
    c = double(java.lang.Character.codePointOf(key));
catch
    bad_(['unknown character name \N{' s '}']);
end
end

function bad_(msg)
error('convertu:regex', '%s', msg);
end
% an extra line to even the total number
