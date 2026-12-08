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
%
%   In GNU Octave, whose REGEXP is PCRE in UTF-8 mode (where \w, \d, and
%   \s are ASCII only), the pattern is written for PCRE instead:
%   - \w -> [\p{L}\p{N}_] and \d -> \p{Nd}, as Python reads them, and \s
%     -> the characters of str.isspace() (those of trim_); \W, \D, and \S
%     are their complements, also inside a character class, where a class
%     with \W or \S becomes a group, e.g., [a\W] -> (?:[a]|[^\p{L}\p{N}_]);
%   - \v -> \x{b} (a vertical tab, as in Python; a class in PCRE), and
%     \A and \Z -> \A and \z (only the start and the very end, as in
%     Python, where $ also matches before a final newline);
%   - a character above U+FFFF is one \x{...}, also inside [...];
%   - (?P<name>...) -> (...), and (?P=name) and \1 -> \g{1}: Octave renames
%     named groups, so groups are referred to by number, also in the
%     condition of (?(name)yes|no) -> (?(1)yes|no);
%   - the ASCII flag, (?a) or (?a:...), selects PCRE's own (ASCII) \w, \d,
%     and \s, also in \b and \B, and the flags a, u, and x are removed;
%   - while the case is ignored and the ASCII flag is off, a literal i, I,
%     U+0130, or U+0131 -> [i\x{130}\x{131}], and a class that holds one
%     of them, kept as written, -> (?:[...]|[i\x{130}\x{131}]), or
%     (?:(?![i\x{130}\x{131}])[^...]) if negated: Python's case folding
%     treats the four as one letter, PCRE only i and I;
%   - in verbose mode, (?x) or (?x:...), whitespace and comments outside
%     [...] are removed, as Python reads them (a \ in a comment, also in
%     (?#...), takes the next character, also a line end or a ), with
%     it); they still separate tokens, as in Python (below);
%   - a quantifier {m,n} is written in full ({,n} -> {0,n}), and a { that
%     Python reads as a character -> \{;
%   - \+ and \*, and +, * and a literal ^ inside [...], -> \x{2b}, \x{2a}
%     and \x{5e} (a ^ stays literal when \W or \S is taken out); a
%     possessive + after {m} in a lookbehind is dropped: Octave rewrites
%     a lookbehind that holds a + or * (with a warning).
%   As Python, the translation also rejects these patterns: a quantifier
%   *, +, ?, or {m,n} of variable width in a lookbehind (not in a
%   lookahead inside it), a quantifier after a comment or verbose
%   whitespace that follows another quantifier or a ( (a+ ? or ( ?:a), a
%   reference or a condition naming an open group, a group that is not
%   defined, or a group of the same lookbehind, a range with \w, \W, \s,
%   \S, \d, or \D at either end, an octal escape above \377, a group name
%   that is not an identifier (str.isidentifier(), from the Unicode 16.0
%   tables of id_data.txt), (?<name>...), global flags after the start,
%   global ASCII and Unicode flags together, a quantifier after an anchor,
%   unknown extensions such as (?|...) and (?R), and (*VERB).
%   It does not check everything Python checks, e.g., a lookbehind with
%   alternatives or conditional branches of different widths, such as
%   (?<=a|bc), runs in Octave (Python rejects it), and (?<=(?:a*){0}), of
%   width 0 in Python, is rejected. Under the ASCII flag, case folding
%   stays that of Unicode ((?ai)é matches É, not in Python), and \B
%   matches an empty text, as in Python 3.14 and later (not 3.13 and
%   earlier); a back reference compares case by PCRE2's folds.
pcre = is_octave_();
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
if pcre
    W = '\p{L}\p{N}_';
    S = ['\x{9}-\x{d}\x{1c}-\x{20}\x{85}\x{a0}\x{1680}\x{2000}-\x{200a}' ...
         '\x{2028}\x{2029}\x{202f}\x{205f}\x{3000}'];
end
w = ['[' W ']'];
n = numel(p);
out = cell(1, n);
k = 0;
i = 1;
cls = false;                                    % inside [...]
k0 = 0;                                         % the token of its [
neg = false;                                    % [^...]
nW = false;                                     % \W in it (PCRE)
nS = false;                                     % \S in it (PCRE)
names = {};                                     % of the groups (PCRE)
g = 0;                                          % groups so far (PCRE)
lb = zeros(1, 0);                               % open groups: 1 lookbehind,
gs = zeros(1, 0);                               % 2 lookahead; number or 0;
as = false(0, 3);                               % the flags outside (PCRE)
gc = false(1, 0);                               % groups closed (PCRE)
asc = false;                                    % the ASCII flag (PCRE)
cref = 0;                                       % highest (?(n) (PCRE)
ci = 0;                                         % last item of [...]: 1 a
rr = false;                                     % character, 2 \w etc.; a-
qp = false;                                     % last token {m,n} (PCRE)
ap = false;                                     % last token an anchor (PCRE)
gf = true;                                      % global flags allowed (PCRE)
lbg = 0;                                        % first group of a lookbehind
vb = false;                                     % verbose, (?x) (PCRE)
ic = true;                                      % case ignored (PCRE)
ga = '';                                        % global a and u (PCRE)
rq = false;                                     % last token a quantifier,
op = false;                                     % last token (, and ignored
gp = false;                                     % text since then (PCRE)
while i <= n
    c = p(i);
    if pcre && vb && ~cls && any(c == [9:13 32 35])
        % verbose: whitespace and comments to the end of the line are
        % skipped; as in Python, they separate tokens (below), and a \ in
        % a comment takes the next character, also a line end, with it
        if c == '#'
            i = i + 1;
            while i <= n && p(i) ~= 10
                if p(i) == '\' && i == n
                    bad_('bad escape (end of pattern)');
                end
                i = i + 1 + (p(i) == '\');
            end
        end
        i = i + 1;
        gp = true;
        continue
    end
    wc = cls;
    it = 0;                                     % this item of [...]
    qn = false;
    an = false;
    kg = false;
    if pcre && ap && ~cls && (any(c == '*+?') || (c == '{' && ...
            ~isempty(regexp(p(i:end), '^\{([0-9]+(,[0-9]*)?|,[0-9]*)\}', ...
                            'once'))))
        bad_('nothing to repeat');                % as Python: ^* or \b{2}
    end
    if pcre && gp && ~cls && (any(c == '*+?') || (c == '{' && ...
            ~isempty(regexp(p(i:end), '^\{([0-9]+(,[0-9]*)?|,[0-9]*)\}', ...
                            'once'))))
        % a quantifier after ignored text (a comment, or whitespace in
        % verbose mode) is not joined to the token before, as in Python
        if rq
            bad_('multiple repeat');              % a+ ? or a+(?#c)?
        elseif op
            bad_('nothing to repeat');            % ( ?:a)
        end
    end
    if c == '\'
        if i == n
            bad_('a pattern cannot end with \');
        end
        d = p(i + 1);
        i = i + 2;
        it = 1 + any(d == 'wWsSdD');
        an = ~cls && any(d == 'bBAZ');
        ww = w;
        if pcre && asc
            ww = '\w';                % the ASCII flag: PCRE's own classes
        end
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
                    t = ['(?:(?<=' ww ')(?!' ww ')|(?<!' ww ')(?=' ww '))'];
                end
            case 'B'
                outside_(cls, d);
                t = ['(?:(?<=' ww ')(?=' ww ')|(?<!' ww ')(?!' ww '))'];
            case 'A'
                outside_(cls, d);
                t = pick_(pcre, '\A', '^');
            case 'Z'
                outside_(cls, d);
                t = pick_(pcre, '\z', '$');
            case 'w'
                t = pick_(cls, W, w);
                if pcre && asc
                    t = '\w';
                end
            case 'W'
                t = pick_(cls, '\W', ['[^' W ']']);
                if pcre && asc
                    t = '\W';
                elseif cls && pcre
                    nW = true;                     % at the end of [...]
                    t = '';
                end
            case 's'
                t = pick_(cls, S, ['[' S ']']);
                if pcre && asc
                    t = '\s';                       % [\t-\r ], as Python
                end
            case 'S'
                t = pick_(cls, '\S', ['[^' S ']']);
                if pcre && asc
                    t = '\S';
                elseif cls && pcre
                    nS = true;
                    t = '';
                end
            case {'d', 'D', 'n', 'r', 't', 'f', 'v', 'a'}
                t = ['\' d];
                if pcre && (d == 'v' || (~asc && any(d == 'dD')))
                    t = pick_(d == 'v', '\x{b}', ...
                              pick_(d == 'd', '\p{Nd}', '\P{Nd}'));
                end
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
                    t = oct_(base2dec([d p(i:j - 1)], 8), cls, pcre);
                    i = j;
                elseif d <= '7' && oct(i) && oct(i + 1)
                    t = oct_(base2dec(p(i - 1:i + 1), 8), cls, pcre);
                    i = i + 2;
                elseif cls
                    bad_(['bad escape \' d ' inside [...]']);
                else
                    t = ['\' d];
                    if i <= n && p(i) >= '0' && p(i) <= '9'
                        t = [t p(i)];                      %#ok<AGROW>
                        i = i + 1;
                    end
                    if pcre
                        % as Python: a group that exists and is closed
                        j = str2double(t(2:end));
                        if j > g
                            bad_(sprintf('invalid group reference %d', j));
                        elseif ~gc(j)
                            bad_('cannot refer to an open group');
                        end
                        lbref_(lb, j, lbg);
                        t = ['\g{' t(2:end) '}'];
                    end
                end
            otherwise
                if (d >= 'a' && d <= 'z') || (d >= 'A' && d <= 'Z')
                    bad_(['bad escape \' d]);
                elseif d > 127
                    t = d;
                    while pcre && d >= 192 && i <= n && ...
                            p(i) >= 128 && p(i) < 192
                        t = [t p(i)];                      %#ok<AGROW>
                        i = i + 1;
                    end
                elseif pcre && any(d == '+*')
                    t = sprintf('\\x{%x}', d);         % not for Octave
                else
                    t = ['\' d];
                end
        end
    elseif cls
        i = i + 1;
        if c == ']'
            cls = false;
            t = ']';
            fi = pcre && ic && ~asc && ...
                 fold_([out{k0}(2 + neg:end) out{k0 + 1:k}]);
            if nW || nS
                % PCRE: [items\W\S] -> (?:[items]|[^W]|[^S]), and
                % [^items\W\S] -> (?:(?=[W])(?=[S])[^items])
                o = out{k0};
                t = set_(neg, [o(2 + neg:end) out{k0 + 1:k} t(1:end - 1)], ...
                         nW, nS, W, S);
                k = k0 - 1;
            end
            if fi
                % Python's case folding of i: a set that holds one of i, I,
                % U+0130 and U+0131 holds all four; the set itself is kept
                % as written (so that no - forms a new range)
                t = [out{k0:k} t];               %#ok<AGROW>
                k = k0 - 1;
                if neg
                    t = ['(?:(?![i\x{130}\x{131}])' t ')'];  %#ok<AGROW>
                else
                    t = ['(?:' t '|[i\x{130}\x{131}])'];  %#ok<AGROW>
                end
            end
        elseif pcre && c == '-' && ci > 0 && ~rr && i <= n && p(i) ~= ']'
            % a range (as Python: between two characters)
            if ci == 2
                bad_('bad character range');
            end
            rr = true;
            t = c;
        elseif c == '['
            t = '\[';
            it = 1;
        elseif pcre && any(c == '+*^')
            % a literal ^ too: when \W or \S is taken out, the other items
            % may form a new class, where a first ^ would negate it
            t = sprintf('\\x{%x}', c);
            it = 1;
        else
            t = c;
            it = c < 128 || c >= 192;           % not a UTF-8 continuation
        end
    elseif c == '['
        cls = true;
        k0 = k + 1;
        neg = false;
        nW = false;
        nS = false;
        t = '[';
        i = i + 1;
        if i <= n && p(i) == '^'
            neg = true;
            t = '[^';
            i = i + 1;
        end
        ci = 0;
        rr = false;
        if i <= n && p(i) == ']'
            t = [t '\]'];                       %#ok<AGROW>
            i = i + 1;
            ci = 1;
        end
    elseif c == '(' && i < n && p(i + 1) == '?'
        e = '';
        if i + 2 <= n
            e = p(i + 2);
        end
        if any(e == '@?')
            bad_('(?@ and (?? are not allowed');
        elseif e == 'P' && i + 3 <= n && p(i + 3) == '<' && pcre
            % a numbered group; its name is kept for (?P=name)
            r = find(p(i + 4:end) == '>', 1);
            if isempty(r)
                bad_('missing >, unterminated name');
            end
            x = p(i + 4:i + 2 + r);
            if isempty(x) || any(strcmp(names, x)) || ~id_(x)
                bad_(['bad group name ' x]);
            end
            g = g + 1;
            names{g} = x;                               %#ok<AGROW>
            gc(g) = false;
            [lb, gs, as] = push_(lb, gs, as, 0, g, [asc vb ic]);
            t = '(';
            i = i + 4 + r;
        elseif e == 'P' && i + 3 <= n && p(i + 3) == '<'
            t = '(?<';
            i = i + 4;
        elseif e == 'P' && i + 3 <= n && p(i + 3) == '='
            r = find(p(i + 4:end) == ')', 1);
            if isempty(r)
                bad_('unterminated (?P=');
            end
            t = ['\k<' p(i + 4:i + 2 + r) '>'];
            if pcre
                j = find(strcmp(names, p(i + 4:i + 2 + r)), 1);
                if isempty(j)
                    bad_(['unknown group name ' p(i + 4:i + 2 + r)]);
                elseif ~gc(j)
                    bad_('cannot refer to an open group');
                end
                lbref_(lb, j, lbg);
                t = sprintf('\\g{%d}', j);
            end
            i = i + 4 + r;
        elseif e == 'P'
            bad_('unknown extension (?P');
        elseif e == '#'
            r = find(p(i + 3:end) == ')', 1);
            if pcre
                % as Python: a \ takes the next character with it, also a )
                j = i + 3;
                while j <= n && p(j) ~= ')'
                    if p(j) == '\' && j == n
                        bad_('bad escape (end of pattern)');
                    end
                    j = j + 1 + (p(j) == '\');
                end
                r = pick_(j > n, [], j - i - 2);
            end
            if isempty(r)
                bad_('unterminated comment');
            end
            t = '';
            i = i + 3 + r;
            an = ap;
            kg = true;
        elseif pcre && e == '('
            % (?(n)yes|no) or (?(name)yes|no): the condition is not a group;
            % Octave knows no names, so a name -> its number
            r = find(p(i + 3:end) == ')', 1);
            if isempty(r)
                bad_('missing ), unterminated name');
            end
            x = p(i + 3:i + 1 + r);
            if ~isempty(x) && all(x >= '0' & x <= '9')
                j = str2double(x);
                if j == 0
                    bad_('bad group number');
                end
                cref = max(cref, j);            % to exist at the end
            else
                j = find(strcmp(names, x), 1);
                if isempty(j)
                    bad_(['unknown group name ' x]);
                end
            end
            if any(lb == 1) && (j > g || ~gc(j))
                bad_('cannot refer to an open group');   % as Python
            end
            lbref_(lb, j, lbg);
            t = sprintf('(?(%d)', j);
            i = i + 3 + r;
            [lb, gs, as] = push_(lb, gs, as, 0, 0, [asc vb ic]);
        elseif pcre && any(e == 'aiLmsux-')
            % flags: a (ASCII) and u (Unicode) select the classes, and only
            % i, m, s, and x go to PCRE
            x = regexp(p(i + 2:end), '^[aiLmsux]*(-[a-zA-Z]*)?[:)]', ...
                       'match', 'once');
            if isempty(x)
                bad_('bad inline flags');
            end
            r = find(x == '-', 1);
            if isempty(r)
                r = numel(x);
            end
            a = x(1:r - 1);
            b = x(r:end - 1);
            if any(a == 'L')
                bad_('bad inline flags: cannot use L flag with a str pattern');
            elseif any(a == 'a') && any(a == 'u')
                bad_('bad inline flags: flags a and u are incompatible');
            elseif strcmp(b, '-') || (x(end) == ')' && ~isempty(b)) || ...
                   any(~ismember(b(2:end), 'imsx'))
                bad_('bad inline flags');
            elseif any(ismember(a, b))
                bad_('bad inline flags: flag turned on and off');
            end
            % x is done here (whitespace and comments are skipped)
            y = a(ismember(a, 'ims'));
            z = b(ismember(b, 'ims'));
            if ~isempty(z)
                z = ['-' z];                            %#ok<AGROW>
            end
            t = ['(?' y z x(end)];
            i = i + 2 + numel(x);
            if x(end) == ')'
                if ~gf
                    bad_('global flags not at the start of the expression');
                end
                ga = unique([ga a(ismember(a, 'au'))]);
                if numel(ga) > 1
                    bad_('ASCII and UNICODE flags are incompatible');
                end
                kg = true;
                an = ap;
                if isempty(y)
                    t = '';
                end
                asc = asc || any(a == 'a');     % global flags
                vb = vb || any(a == 'x');
            else
                [lb, gs, as] = push_(lb, gs, as, 0, 0, [asc vb ic]);
                if any(a == 'a')
                    asc = true;
                elseif any(a == 'u')
                    asc = false;
                end
                vb = (vb || any(a == 'x')) && ~any(b == 'x');
                ic = (ic || any(a == 'i')) && ~any(b == 'i');
            end
        elseif pcre && ~any(e == ':=!<>')
            bad_(['unknown extension (?' e]);
        elseif pcre && e == '<' && ~(i + 3 <= n && any(p(i + 3) == '=!'))
            bad_('unknown extension (?<');
        else
            t = '(?';
            i = i + 2;
            if pcre                                % (?<= and (?<! too
                if e == '<' && ~any(lb == 1)
                    lbg = g + 1;              % groups from here: this one's
                end
                [lb, gs, as] = push_(lb, gs, as, ...
                    (e == '<') + 2 * any(e == '=!'), 0, [asc vb ic]);
            end
        end
    else
        t = c;
        i = i + 1;
        an = any(c == '^$');
        while pcre && c >= 192 && i <= n && p(i) >= 128 && p(i) < 192
            t = [t p(i)];                                  %#ok<AGROW>
            i = i + 1;
        end
        if pcre && c == '(' && i <= n && p(i) == '*'
            bad_('nothing to repeat');              % (*VERB) of PCRE
        elseif pcre && c == '('
            g = g + 1;                             % a numbered group
            gc(g) = false;
            [lb, gs, as] = push_(lb, gs, as, 0, g, [asc vb ic]);
        elseif pcre && c == ')' && ~isempty(lb)
            if gs(end) > 0
                gc(gs(end)) = true;
            end
            asc = as(end, 1);
            vb = as(end, 2);
            ic = as(end, 3);
            lb(end) = [];
            gs(end) = [];
            as(end, :) = [];
        elseif pcre && c == '{'
            % as Python: {m}, {m,}, {,n}, {m,n}, and {,} are quantifiers,
            % written in full for PCRE, and another { is a character; in a
            % lookbehind, only {m} and {m,m} keep the width
            x = regexp(p(i:end), '^[0-9]*(,[0-9]*)?\}', 'match', 'once');
            t = '\{';
            if numel(x) > 1
                r = find(x == ',', 1);
                lo = str2double(['0' x(1:min([r, numel(x)]) - 1)]);
                hi = lo;
                if ~isempty(r)
                    hi = str2double(x(r + 1:end - 1));    % NaN: no maximum
                end
                if hi < lo
                    bad_('min repeat greater than max repeat');
                elseif inlb_(lb) && ~(lo == hi)
                    bad_('look-behind requires fixed-width pattern');
                elseif isempty(r)
                    t = sprintf('{%d}', lo);
                elseif isnan(hi)
                    t = sprintf('{%d,}', lo);
                else
                    t = sprintf('{%d,%d}', lo, hi);
                end
                i = i + numel(x);
                qn = true;
            end
        elseif pcre && inlb_(lb) && any(c == '*+?')
            % a quantifier of variable width, as Python (not in a
            % lookahead inside the lookbehind); after {m}, + is possessive
            % (dropped: Octave would rewrite the lookbehind) and ? lazy
            if ~qp
                bad_('look-behind requires fixed-width pattern');
            elseif c == '+'
                t = '';
            elseif c == '*'
                bad_('multiple repeat');
            end
        end
    end
    if pcre && wc && it > 0                     % an item of [...]
        if rr && it == 2
            bad_('bad character range');
        elseif rr
            rr = false;
            ci = 0;
        else
            ci = it;
        end
    end
    if pcre && ic && ~asc && ~wc && any(strcmp(t, {'i', 'I', '\x{69}', ...
            '\x{49}', '\x{130}', '\x{131}', char([196 176]), char([196 177])}))
        t = '[i\x{130}\x{131}]';          % Python's case folding of i
    end
    if pcre && (~isempty(t) || (~wc && any(c == '*+?')))
        rq = ~wc && (qn || any(c == '*+?'));
        op = strcmp(t, '(');
        gp = false;
    elseif pcre
        gp = true;                              % e.g., (?#...) or (?i)
    end
    qp = qn;
    ap = pcre && an;
    gf = gf && kg;
    k = k + 1;
    out{k} = t;
end
if cls
    bad_('unterminated character set');
elseif pcre && cref > g
    bad_(sprintf('invalid group reference %d', cref));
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
% a code point as a MATLAB escape (a surrogate pair above U+FFFF), or as a
% PCRE escape in Octave (one escape, also inside [...])
if c > 1114111 || (c >= 55296 && c <= 57343)
    bad_('bad character code');
elseif c <= 65535 || is_octave_()
    t = sprintf('\\x{%x}', c);
elseif cls
    bad_('a character above U+FFFF cannot be inside [...]');
else
    c = c - 65536;
    t = sprintf('(?:\\x{%x}\\x{%x})', 55296 + floor(c / 1024), ...
                56320 + mod(c, 1024));
end
end

function t = oct_(c, cls, pcre)
% an octal escape: above \377 rejected, as Python, in Octave
if pcre && c > 255
    bad_('octal escape value outside of range 0-0o377');
end
t = code_(c, cls);
end

function [lb, gs, as] = push_(lb, gs, as, b, j, a)
% PCRE: an open group (1 lookbehind, 2 lookahead, or 0; its number or 0;
% the flags ASCII, verbose, and case ignored outside)
lb(end + 1) = b;
gs(end + 1) = j;
as(end + 1, :) = a;
end

function y = inlb_(lb)
% PCRE: in a lookbehind, and not in a lookahead inside it
k = find(lb, 1, 'last');
y = ~isempty(k) && lb(k) == 1;
end

function y = fold_(items)
% PCRE: whether a character class holds i, I, U+0130, or U+0131, all of
% which Python's case folding then matches (PCRE's only i and I)
y = false;
try
    for c = {'i', 'I', char([196 176]), char([196 177])}
        y = y || ~isempty(regexp(c{1}, ['[' items ']'], 'once', 'ignorecase'));
    end
catch
end
end

function lbref_(lb, j, lbg)
% PCRE: as Python, no reference to a group of the same lookbehind
if any(lb == 1) && j >= lbg
    bad_('cannot refer to group defined in the same lookbehind subpattern');
end
end

function y = id_(x)
% PCRE: a group name as Python's str.isidentifier(), from the tables of
% id_data.txt (read once; tools/make_unicode_data.py)
persistent F O
if isempty(F)
    txt = fileread(fullfile(fileparts(mfilename('fullpath')), 'id_data.txt'));
    w = strsplit(strtrim(txt), '\n');
    k = find(strncmp(w, 'other ', 6));
    F = reshape(sscanf(sprintf('%s ', w{3:k - 1}), '%d'), 2, []);
    O = reshape(sscanf(sprintf('%s ', w{k + 1:end}), '%d'), 2, []);
end
c = cps_(x);
y = ~isempty(c) && in_(c(1), F);
for j = 2:numel(c)
    y = y && in_(c(j), O);
end
end

function y = in_(c, R)
% c in one of the ranges R(:, j) = [first; last]
y = any(c >= R(1, :) & c <= R(2, :));
end

function t = set_(neg, items, nW, nS, W, S)
% PCRE: a character class with \W or \S (the complements of the sets W and
% S), which a class cannot hold with Unicode properties, as a group
if neg
    t = '(?:';
    if nW
        t = [t '(?=[' W '])'];
    end
    if nS
        t = [t '(?=[' S '])'];
    end
    if isempty(items)
        t = [t '(?s:.))'];
    else
        t = [t '[^' items '])'];
    end
else
    a = {};
    if ~isempty(items)
        a{end + 1} = ['[' items ']'];
    end
    if nW
        a{end + 1} = ['[^' W ']'];
    end
    if nS
        a{end + 1} = ['[^' S ']'];
    end
    t = ['(?:' strjoin(a, '|') ')'];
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
