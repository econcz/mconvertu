function [q, alphabet] = py2mat_(p, refs, wide, lowerA)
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
%     nothing;
%   - expand special Unicode case families in literals, classes and ranges.
%     A scoped (?-i:...) keeps the spelling.
%   For backreferences, ALPHABET maps the matching copy to a reversible
%   spelling. In MATLAB with Java, explicit ASCII and Unicode flags also
%   use this translation. Q then uses java.util.regex.Pattern:
%   unlike REGEXP it remembers the last iteration of a repeated capture.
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
%   - with the ASCII flag on, the four forms of i stay separate except
%     for the ASCII pair;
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
%   earlier).
if nargin < 2
    refs = false;
end
if nargin < 3
    wide = [];
end
pcre = is_octave_();
jvm = refs && ~pcre;
% In an entirely caseless rule, compare ASCII references exactly on a
% matching copy with just A-Z lowered. Preserve the subject spelling if
% even one group switches off ignore-case.
% The first pass sees the entire rule before it dispatches the PCRE
% reference pass. Only a parsed flag header can disable ASCII lowering.
if nargin < 4
    lowerA = false;
end
exactScope = false;
useLower = false;
% Java has no conditional groups. When needed, capture an empty marker
% inside each capture so a conditional can test participation, not text.
markers = jvm && ~isempty(strfind(p, '(?('));                    %#ok<STREMP>
forms = {'i', 'I', chr_(304), chr_(305)};
allI = '[iI\x{130}\x{131}]';
ref = false;
wideClass = false;
alphabet = [];
if refs
    % Case-insensitive references equate i, I and U+0130, as both
    % engines equate k, K and the Kelvin sign. Python compares simple
    % lowercase forms: long s, final sigma, etc. must not fold further.
    % Only the subject is in NFC; guard literal pattern spellings too.
    % Keep U+FB05 distinct from U+FB06. Use another nonword mark for
    % U+0345 so that \w and \b still see a mark, not a letter.
    variants = [305 383 962 181 976 977 981 982 1008 1009 1013 ...
                7296:7304 7835 64261];
    alphabet = [105 73  304 75 107 837 variants; ...
                107 75 8490 73 105 832 63744 + (0:numel(variants) - 1)];
    if ~isempty(wide)
        alphabet = [alphabet wide(1:2, :)];
    end
end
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
if pcre || jvm
    W = '\p{L}\p{N}_';
    if jvm && ~isempty(wide) && any(wide(3, :))
        % Class membership is tested before recoding. Include both
        % spellings even if Java knows only one and the text has one.
        pair = wide([1 3], wide(3, :) ~= 0);
        W = [W sprintf('\\x{%x}', unique(pair))];
    end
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
extra = [];                                     % case partners inside [...]
nW = false;                                     % \W in it (PCRE)
nS = false;                                     % \S in it (PCRE)
names = {};                                     % of the groups (PCRE)
g = 0;                                          % groups so far (PCRE)
lb = zeros(1, 0);                               % open groups: 1 lookbehind,
gs = zeros(1, 0);                               % 2 lookahead; number or 0;
as = false(0, 3);                               % the flags outside
gc = false(1, 0);                               % groups closed (PCRE)
one = false(1, 0);                              % single-character captures
width = [];                                     % current branch
lastWidth = [];                                 % atom a quantifier binds to
branches = [];                                  % previous alternatives
asc = false;                                    % the ASCII flag (PCRE)
cref = 0;                                       % highest (?(n) (PCRE)
ci = 0;                                         % last item of [...]: 1 a
rr = false;                                     % character, 2 \w etc.; a-
qp = false;                                     % last token {m,n} (PCRE)
ap = false;                                     % last token an anchor (PCRE)
gf = true;                                      % global flags allowed (PCRE)
lbg = 0;                                        % first group of a lookbehind
vb = false;                                     % verbose, (?x)
ic = true;                                      % case ignored
ga = '';                                        % global a and u (PCRE)
rq = false;                                     % last token a quantifier,
op = false;                                     % last token (, and ignored
gp = false;                                     % text since then (PCRE)
while i <= n
    c = p(i);
    if vb && ~cls && any(c == [9:13 32 35])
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
    depth = numel(gs);
    step = 1;                                   % one decoded atom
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
        if (pcre || jvm) && asc
            ww = '\w';                % the ASCII flag: PCRE's own classes
        end
        switch d
            case 'x'
                [t, i] = hex_(p, i, 2, cls);
            case 'u'
                [t, i] = hex_(p, i, 4, cls);
            case 'U'
                % A later reference may select Java. Defer the native
                % restriction until we have read the complete pattern.
                [t, i] = hex_(p, i, 8, cls, jvm || (cls && ~pcre));
                if cls && ~pcre && endpoint_(t) > 65535
                    wideClass = true;
                end
            case 'N'
                if i > n || p(i) ~= '{'
                    bad_('\N must be followed by {name}');
                end
                e = find(p(i:end) == '}', 1);
                if isempty(e)
                    bad_('unterminated \N{');
                end
                cp = name_(p(i + 1:i + e - 2));
                if cp > 65535 && ~pcre && (jvm || usejava('jvm'))
                    % The Java pattern and the compact comparison alphabet
                    % both address a Unicode scalar, including in ranges.
                    wideClass = true;
                    t = sprintf('\\x{%x}', cp);
                else
                    t = code_(cp, cls);
                end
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
                if pcre || jvm
                    % Python 3.12 requires text on at least one side.
                    t = ['(?!\A\z)' t];                      %#ok<AGROW>
                else
                    ref = true;                    % use Java when present
                end
            case 'A'
                outside_(cls, d);
                t = pick_(pcre, '\A', '^');
            case 'Z'
                outside_(cls, d);
                t = pick_(pcre, '\z', '$');
            case 'w'
                t = pick_(cls, W, w);
                if (pcre || jvm) && asc
                    t = '\w';
                end
            case 'W'
                if cls && ~pcre
                    ref = true;              % complement the full word set
                end
                t = pick_(cls, '\W', ['[^' W ']']);
                if (pcre || jvm) && asc
                    t = '\W';
                elseif cls && (pcre || jvm)
                    nW = true;                     % at the end of [...]
                    t = '';
                end
            case 's'
                t = pick_(cls, S, ['[' S ']']);
                if (pcre || jvm) && asc
                    t = '\s';                       % [\t-\r ], as Python
                end
            case 'S'
                t = pick_(cls, '\S', ['[^' S ']']);
                if (pcre || jvm) && asc
                    t = '\S';
                elseif cls && (pcre || jvm)
                    nS = true;
                    t = '';
                end
            case 'v'
                % Java and PCRE interpret \v as a whole vertical class.
                t = '\x{b}';
            case {'d', 'D', 'n', 'r', 't', 'f', 'a'}
                t = ['\' d];
                if pcre && ~asc && any(d == 'dD')
                    t = pick_(d == 'd', '\p{Nd}', '\P{Nd}');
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
                    ref = true;
                    if i <= n && p(i) >= '0' && p(i) <= '9'
                        t = [t p(i)];                      %#ok<AGROW>
                        i = i + 1;
                    end
                    if pcre || jvm
                        % as Python: a group that exists and is closed
                        j = str2double(t(2:end));
                        if j > g
                            bad_(sprintf('invalid group reference %d', j));
                        elseif ~gc(j)
                            bad_('cannot refer to an open group');
                        end
                        lbref_(lb, j, lbg);
                        step = 2 - one(j);
                        useLower = useLower || (lowerA && asc);
                        t = reference_(j, pcre, refs && asc, one(j), ...
                                       markers, inlb_(lb), lowerA);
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
                 fold_([out{k0}(2 + neg:end) out{k0 + 1:k}], forms);
            if nW || nS
                % PCRE: [items\W\S] -> (?:[items]|[^W]|[^S]), and
                % [^items\W\S] -> (?:(?=[W])(?=[S])[^items])
                o = out{k0};
                t = set_(neg, [o(2 + neg:end) out{k0 + 1:k} t(1:end - 1)], ...
                         nW, nS, W, S);
                k = k0 - 1;
            end
            if fi || refs || ~isempty(extra) || (pcre && asc && ic)
                % Python's case folding of i: a set that holds one of i, I,
                % U+0130 and U+0131 holds all four; the set itself is kept
                % as written (so that no - forms a new range)
                t = [out{k0:k} t];               %#ok<AGROW>
                k = k0 - 1;
                if fi || ~isempty(extra)
                    add = allI;
                    if ~fi
                        add = ['[' chr_(unique(extra)) ']'];
                    end
                    if neg
                        t = ['(?:(?!' add ')' t ')'];       %#ok<AGROW>
                    else
                        t = ['(?:' t '|' add ')'];          %#ok<AGROW>
                    end
                end
            end
        elseif c == '-' && ci > 0 && ~rr && i <= n && p(i) ~= ']'
            % a range (as Python: between two characters)
            if ci == 2
                bad_('bad character range');
            end
            rr = true;
            t = c;
        elseif c == '['
            t = '\[';
            it = 1;
        elseif (pcre || jvm) && any(c == '+*^')
            % a literal ^ too: when \W or \S is taken out, the other items
            % may form a new class, where a first ^ would negate it
            t = sprintf('\\x{%x}', c);
            it = 1;
        elseif ~pcre && c >= 55296 && c <= 56319 && i <= n && ...
                p(i) >= 56320 && p(i) <= 57343
            % Compare range endpoints as scalars, not surrogate halves.
            wideClass = true;
            t = [c p(i)];
            i = i + 1;
            it = 1;
        else
            t = c;
            % Only Octave stores UTF-8 continuation bytes in a char array.
            it = ~pcre || c < 128 || c >= 192;
        end
    elseif c == '['
        cls = true;
        k0 = k + 1;
        neg = false;
        nW = false;
        nS = false;
        extra = [];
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
            left = double(']');                 % first literal in []-x]
        end
    elseif c == '(' && i < n && p(i + 1) == '?'
        e = '';
        if i + 2 <= n
            e = p(i + 2);
        end
        if any(e == '@?')
            bad_('(?@ and (?? are not allowed');
        elseif e == ')'
            % Java accepts an empty flag list, but Python skips the rule.
            bad_('unknown extension (?)');
        elseif e == 'P' && i + 3 <= n && p(i + 3) == '<' && (pcre || jvm)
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
            % Do not expand an i in the group name.
            r = find(p(i + 4:end) == '>', 1);
            if isempty(r)
                bad_('missing >, unterminated name');
            end
            t = ['(?<' p(i + 4:i + 3 + r)];
            i = i + 4 + r;
            [lb, gs, as] = push_(lb, gs, as, 0, 0, [asc vb ic]);
        elseif e == 'P' && i + 3 <= n && p(i + 3) == '='
            ref = true;
            r = find(p(i + 4:end) == ')', 1);
            if isempty(r)
                bad_('unterminated (?P=');
            end
            t = ['\k<' p(i + 4:i + 2 + r) '>'];
            if pcre || jvm
                j = find(strcmp(names, p(i + 4:i + 2 + r)), 1);
                if isempty(j)
                    bad_(['unknown group name ' p(i + 4:i + 2 + r)]);
                elseif ~gc(j)
                    bad_('cannot refer to an open group');
                end
                lbref_(lb, j, lbg);
                step = 2 - one(j);
                useLower = useLower || (lowerA && asc);
                t = reference_(j, pcre, refs && asc, one(j), ...
                               markers, inlb_(lb), lowerA);
            end
            i = i + 4 + r;
        elseif e == 'P'
            bad_('unknown extension (?P');
        elseif e == '#'
            % In a comment a \ takes the next character with it, also a ).
            j = i + 3;
            while j <= n && p(j) ~= ')'
                if p(j) == '\' && j == n
                    bad_('bad escape (end of pattern)');
                end
                j = j + 1 + (p(j) == '\');
            end
            if j > n
                bad_('unterminated comment');
            end
            t = '';
            i = j + 1;
            an = ap;
            step = 0;
            kg = true;
        elseif e == '(' && (pcre || jvm || usejava('jvm'))
            % (?(n)yes|no) or (?(name)yes|no): the condition is not a group;
            % Octave knows no names, so a name -> its number
            r = find(p(i + 3:end) == ')', 1);
            if isempty(r)
                bad_('missing ), unterminated name');
            end
            x = p(i + 3:i + 1 + r);
            ref = true;
            if ~pcre && ~jvm
                % Resolve group names in the second pass.
                i = i + 3 + r;
                [lb, gs, as] = push_(lb, gs, as, 0, 0, [asc vb ic]);
                continue
            elseif ~isempty(x) && all(x >= '0' & x <= '9')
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
            if jvm
                t = sprintf('(?:(?=\\%d)', 2 * j);
                lb(end) = -2 * j;                 % pending false branch
            end
        elseif ~pcre && ~jvm && any(e == 'aimsux-')
            % Keep MATLAB's modifiers, tracking the case setting of
            % scoped groups through ordinary groups nested inside them.
            x = regexp(p(i + 2:end), '^[aimsux]*(-[imsx]+)?[:)]', ...
                       'match', 'once');
            if isempty(x)
                bad_('bad inline flags');
            end
            % Native regexp does not honor ASCII and Unicode scopes.
            % Parse the entire rule with the same flag stack used for
            % references, even when it contains only literals or sets.
            if any(x == 'a' | x == 'u') && usejava('jvm')
                [q, alphabet] = py2mat_(p, true);
                return
            end
            if x(end) == ':'
                [lb, gs, as] = push_(lb, gs, as, 0, 0, [asc vb ic]);
            end
            if any(x == 'i')
                ic = isempty(regexp(x, '-.*i', 'once'));
            end
            if any(x == 'x')
                vb = isempty(regexp(x, '-.*x', 'once'));
            end
            % Whitespace and comments were handled here. Leaving x on
            % would let MATLAB reinterpret a # in a nested (?-x:...).
            flags = strrep(x, 'x', '');
            flags = strrep(flags, '-:', ':');
            t = ['(?' flags];
            if strcmp(t, '(?)')
                t = '';
            end
            i = i + 2 + numel(x);
        elseif (pcre || jvm) && any(e == 'aiLmsux-')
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
            if jvm && any(a == 'a')
                z = [z 'Uu'];                            %#ok<AGROW>
            elseif jvm && any(a == 'u')
                y = [y 'Uu'];                            %#ok<AGROW>
            end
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
                if isempty(y) && isempty(z)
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
                exactScope = exactScope || any(b == 'i');
                ic = (ic || any(a == 'i')) && ~any(b == 'i');
            end
        elseif pcre && ~any(e == ':=!<>')
            bad_(['unknown extension (?' e]);
        elseif pcre && e == '<' && ~(i + 3 <= n && any(p(i + 3) == '=!'))
            bad_('unknown extension (?<');
        else
            t = '(?';
            i = i + 2;
            if ~pcre && ~jvm
                [lb, gs, as] = push_(lb, gs, as, 0, 0, [asc vb ic]);
            else                                   % (?<= and (?<! too
                if e == '<' && ~any(lb == 1)
                    lbg = g + 1;              % groups from here: this one's
                end
                [lb, gs, as] = push_(lb, gs, as, ...
                    (e == '<') + 2 * any(e == '=!'), 0, [asc vb ic]);
                if refs
                    % Consume the entire header before measuring the body.
                    last = i + (e == '<');
                    t = [t p(i:last)];                      %#ok<AGROW>
                    i = last + 1;
                end
            end
        end
    else
        t = c;
        i = i + 1;
        an = any(c == '^$');
        if jvm && c >= 55296 && c <= 56319 && i <= n && ...
                p(i) >= 56320 && p(i) <= 57343
            t = [c p(i)];
            i = i + 1;
        end
        while pcre && c >= 192 && i <= n && p(i) >= 128 && p(i) < 192
            t = [t p(i)];                                  %#ok<AGROW>
            i = i + 1;
        end
        if pcre && c == '(' && i <= n && p(i) == '*'
            bad_('nothing to repeat');              % (*VERB) of PCRE
        elseif c == '('
            g = g + 1;                             % a numbered group
            gc(g) = false;
            [lb, gs, as] = push_(lb, gs, as, 0, g, [asc vb ic]);
        elseif jvm && c == '|' && ~isempty(lb) && lb(end) < 0
            t = sprintf('|(?!\\%d)', -lb(end));
            lb(end) = 0;
        elseif c == ')' && ~isempty(lb)
            if refs
                step = width(depth);
                if branches(depth) >= 0 && branches(depth) ~= step
                    step = 2;
                end
                if lb(end) > 0
                    step = 0;                           % assertion
                end
            end
            if gs(end) > 0
                gc(gs(end)) = true;
                one(gs(end)) = step == 1;
                if markers
                    t = '))';
                end
            elseif jvm && lb(end) < 0
                t = sprintf('|(?!\\%d))', -lb(end));
            end
            asc = as(end, 1);
            vb = as(end, 2);
            ic = as(end, 3);
            lb(end) = [];
            gs(end) = [];
            as(end, :) = [];
        elseif (pcre || jvm) && c == '{'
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
                elseif pcre && inlb_(lb) && ~(lo == hi)
                    bad_('look-behind requires fixed-width pattern');
                elseif lo == hi
                    t = sprintf('{%d}', lo);
                elseif isnan(hi)
                    t = sprintf('{%d,}', lo);
                else
                    t = sprintf('{%d,%d}', lo, hi);
                end
                i = i + numel(x);
                % A lazy or possessive modifier belongs to the repeat.
                % It never contributes another character to the capture.
                if i <= n && any(p(i) == '?+')
                    if ~(pcre && inlb_(lb) && p(i) == '+')
                        t = [t p(i)];                       %#ok<AGROW>
                    end
                    i = i + 1;
                end
                % Apply the bounds to the preceding atom below.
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
    if refs && ~cls
        % Track width after decoding. A name, escape, surrogate pair or
        % class contributes one scalar. Count nested groups on closing.
        % Two or more also covers uncertain or variable widths.
        level = numel(gs);
        if level > depth
            width(level) = 0;
            lastWidth(level) = 0;
            branches(level) = -1;
        elseif level > 0
            if ~wc && c == '|'
                if branches(level) < 0
                    branches(level) = width(level);
                elseif branches(level) ~= width(level)
                    branches(level) = 2;
                end
                width(level) = 0;
                lastWidth(level) = 0;
            elseif qn || (~wc && any(c == '*+?'))
                % An omitted atom disappears. A repeated assertion still
                % consumes nothing. Keep earlier atoms in the same branch.
                prev = lastWidth(level);
                if qn && hi == 0
                    step = 0;
                elseif qn && lo == 1 && hi == 1
                    step = prev;
                else
                    step = 2 * (prev ~= 0);
                end
                width(level) = width(level) - prev + step;
                lastWidth(level) = step;
            elseif ~an && ~isempty(t)
                width(level) = width(level) + step;
                lastWidth(level) = step;
            end
        end
    end
    if wc && it > 0                             % an item of [...]
        if ~pcre && it == 1
            % Test the decoded characters, including an escaped endpoint.
            hi = endpoint_(t);
            lo = hi;
            if rr
                lo = left;
                if lo > hi
                    bad_('bad character range');
                end
                % Native ignorecase can fold the endpoints before taking
                % the interval. Use Java's scalar range on the original
                % code points, even when there is no reference.
                if ~jvm && ic && hi > 127 && lo < hi && usejava('jvm')
                    ref = true;
                end
            end
            left = hi;
            if ic && ~asc
                extra = [extra family_(lo, hi)];            %#ok<AGROW>
            end
        end
        if rr && it == 2
            bad_('bad character range');
        elseif rr
            rr = false;
            ci = 0;
        else
            ci = it;
        end
    end
    if pcre && ic && ~asc && ~wc && (any(strcmp(t, forms)) || ...
            any(strcmp(t, {'\x{69}', '\x{49}', '\x{130}', '\x{131}'})))
        t = allI;
    end
    if markers && strcmp(t, '(')
        t = '(()(?:';
    end
    literal = ~wc && ~isempty(t) && (t(1) > 127 || ...
              any(strcmp(t, {'K', 'k', 'S', 's', 'I', 'i', allI})) || ...
              strncmp(t, '\x{', 3));
    if ~pcre && ic && ~asc && literal
        cp = endpoint_(t);
        add = family_(cp, cp);
        if ~isempty(add)
            t = ['[' chr_(add) ']'];
        end
    end
    if pcre && asc && ic && (literal || (wc && ~cls))
        t = ['(?:(?=[\x00-\x7f])(?r:' t ')' ...
             '|(?![\x00-\x7f])(?-i:' t '))'];                %#ok<AGROW>
    end
    if refs && (literal || (wc && ~cls) || ...
                (~wc && ~isempty(wide) && any(strcmp(t, {'\d', '\D'}))))
        t = ref_atom_(t, alphabet, ic, asc, pcre, wide, wc && neg);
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
elseif (pcre || jvm) && cref > g
    bad_(sprintf('invalid group reference %d', cref));
end
q = [out{1:k}];
if useLower
    % Compose with the existing I/K substitution after translating the
    % pattern. The copy used for later rules must keep its original case.
    upper = double('A':'Z');
    small = upper + 32;
    [hit, loc] = ismember(small, alphabet(1, :));
    small(hit) = alphabet(2, loc(hit));
    alphabet(:, ismember(alphabet(1, :), upper)) = [];
    alphabet = [alphabet [upper; small]];
end
if (ref || wideClass) && ~refs && (pcre || usejava('jvm'))
    % Translate references and, on MATLAB, explicit a/u scopes again
    % with the matching alphabet. Ignore comments and octal escapes.
    [q, alphabet] = py2mat_(p, true, [], pcre && ~exactScope);
elseif wideClass && ~jvm
    bad_('a character above U+FFFF cannot be inside [...]');
end
end

function c = endpoint_(t)
% A literal, an escaped character or a code point emitted by code_.
if numel(t) == 1
    c = double(t);
elseif numel(t) == 2 && t(1) == '\'
    controls = 'abtnvfr';
    k = find(controls == t(2), 1);
    if isempty(k)
        c = double(t(2));                      % e.g., \\, \] or \^
    else
        c = 6 + k;                             % U+0007 through U+000D
    end
elseif numel(t) == 2 && t(1) >= 55296 && t(1) <= 56319
    c = cps_(t);
elseif strncmp(t, '\x{', 3) && t(end) == '}'
    c = hex2dec(t(4:end - 1));
else
    c = NaN;
end
end

function t = reference_(j, pcre, ascii, one, markers, behind, lowerA)
if pcre
    t = sprintf('\\g{%d}', j);
    if ascii && lowerA
        t = ['(?-i:' t ')'];
    elseif ascii && one
        % PCRE's r still folds non-ASCII letters into one another.
        t = ['(?:(?=[\x00-\x7f])(?r:' t ')|(?-i:' t '))'];
    elseif ascii
        t = ['(?r:' t ')'];
    end
else
    if markers
        j = 2 * j - 1;
    end
    t = sprintf('(?:\\%d)', j);
    if behind && one
        % Java cannot infer the width of a reference. Check its text in
        % a lookahead, then consume the one scalar the capture represents.
        t = ['(?:(?=' t ')(?s:.))'];
    end
end
end

function add = family_(lo, hi)
% Python 3.12 re.I, Unicode 15.0: special one-character equivalences,
% titlecase triples and asymmetric pairs. Never fold a whole string.
% Expand the positive literal or interval, not a category such as \W:
% U+0345 belongs with iota for literal matching but is still a nonword.
persistent cp group
if isempty(cp)
    sets = {[73 105 304 305], [75 107 8490], [83 115 383], ...
            [181 924 956], [197 229 8491], [223 7838], ...
            452:454, 455:457, 458:460, 497:499, ...
            [837 921 953 8126], [912 8147], [914 946 976], ...
            [917 949 1013], [920 952 977 1012], [922 954 1008], ...
            [928 960 982], [929 961 1009], [931 962 963], ...
            [934 966 981], [937 969 8486], [944 8163], ...
            [1042 1074 7296], [1044 1076 7297], [1054 1086 7298], ...
            [1057 1089 7299], [1058 1090 7300 7301], [1066 1098 7302], ...
            [1122 1123 7303], [7304 42570 42571], [7776 7777 7835], ...
            [64261 64262]};
    cp = [sets{:}];
    group = repelem(1:numel(sets), cellfun(@numel, sets));
end
present = cp >= lo & cp <= hi;
add = [];
if any(present)
    add = cp(ismember(group, group(present)));
end
end

function t = ref_atom_(t, alphabet, ic, asc, pcre, wide, neg)
% Move the members of the original set, never the endpoints of a range.
% Test the alphabet before recoding and keep all other characters as is.
% The answer depends on the arguments alone: keep it for the next call.
persistent memo
if isempty(memo) || memo.Count > 20000
    memo = containers.Map('KeyType', 'char', 'ValueType', 'any');
end
key = sprintf('%d,', size(alphabet, 2), size(wide, 2), alphabet, wide, ...
              ic, asc, pcre, neg, double(t));
if isKey(memo, key)
    t = memo(key);
    return
end
hit = false(1, size(alphabet, 2));
q = t;
if ic
    q = ['(?i)' t];
    if asc && pcre
        q = ['(?r)' q];
    end
end
if ~pcre
    % Test membership in the engine that will match the translated rule.
    flags = pick_(asc, '(?d)', '(?dUu)');
    rx = java.util.regex.Pattern.compile([flags q]);
end
for j = 1:numel(hit)
    ch = chr_(alphabet(1, j));
    if pcre
        hit(j) = ~isempty(regexp(ch, q, 'once'));
    else
        m = rx.matcher(java.lang.String(ch));
        hit(j) = m.matches();
        % Java 11 does not know some cased letters. Check both spellings
        % before negation; never extend an exact or ASCII-only comparison.
        idx = j - (numel(hit) - size(wide, 2));
        if idx > 0 && wide(3, idx) && ic && ~asc && hit(j) == neg
            m = rx.matcher(java.lang.String(chr_(wide(3, idx))));
            hit(j) = m.matches();
        end
    end
end
other = ['(?!(?-i:[' chr_(alphabet(2, :)) ']))' t];
if any(hit)
    t = ['(?:(?-i:[' chr_(alphabet(2, hit)) '])|' other ')'];
else
    t = ['(?:' other ')'];
end
memo(key) = t;
end

function [t, i] = hex_(p, i, m, cls, jvm)
% \x, \u, and \U: exactly m hex digits
h = p(i:min(i + m - 1, numel(p)));
if numel(h) < m || ~all(isstrprop(h, 'xdigit'))
    bad_(sprintf('\\x, \\u or \\U needs %d hex digits', m));
end
c = hex2dec(h);
if nargin == 5 && jvm && c > 65535 && c <= 1114111
    t = sprintf('\\x{%x}', c);
else
    t = code_(c, cls);
end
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

function y = fold_(items, forms)
% Ask the engine about the original class, including ranges and escapes.
% The negator is already gone: the second ^ in [^^] is a literal.
if ~isempty(items) && items(1) == '^'
    items = ['\' items];
end
y = false;
try
    for c = forms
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
