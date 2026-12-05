function s = nfc_(s)
% NFC_ Unicode normalization form C (NFC) of a char row vector.
%   T = NFC_(S) returns S in NFC: canonical decomposition, canonical
%   ordering, and canonical composition (Unicode Standard Annex #15), with
%   the tables of private/nfc_data.txt (generated from Python's
%   unicodedata, see tools/make_unicode_data.py) and Hangul syllables
%   handled algorithmically. S is UTF-16, as MATLAB stores text; code
%   points above U+FFFF are surrogate pairs. A string with no code unit at
%   or above U+0300 is returned at once (it is already in NFC).
if isempty(s) || all(s < 768)
    return
end
T  = tables_();
cp = to_cp_(double(s));
if ~any(T.unsafe(cp + 1))
    return
end
% decompose
out = zeros(1, 4 * numel(cp));
n = 0;
for c = cp
    if c >= 44032 && c <= 55203                    % Hangul syllable
        k = c - 44032;
        d = [4352 + floor(k / 588), 4449 + floor(mod(k, 588) / 28)];
        if mod(k, 28)
            d(end + 1) = 4519 + mod(k, 28);         %#ok<AGROW>
        end
    else
        r = full(T.dec_row(c + 1));
        if r
            d = T.dec(r, :);
            d = d(d > 0);
        else
            d = c;
        end
    end
    out(n + 1:n + numel(d)) = d;
    n = n + numel(d);
end
cp = out(1:n);
% canonical ordering: stable sort of every run of non-starters by class
cc = full(T.ccc(cp + 1));
i = 1;
while i <= n
    if cc(i)
        j = i;
        while j < n && cc(j + 1)
            j = j + 1;
        end
        if j > i
            [~, o] = sort(cc(i:j));                 % stable
            cp(i:j) = cp(i - 1 + o);
            cc(i:j) = cc(i - 1 + o);
        end
        i = j + 1;
    else
        i = i + 1;
    end
end
% compose
if n > 1
    st = 1;                                         % starter position
    last = cc(1);
    if last
        last = 256;                                 % no starter yet
    end
    k = 1;                                          % last kept position
    for i = 2:n
        c = cp(i);
        ci = cc(i);
        x = 0;
        if last < ci || last == 0
            x = compose_(T, cp(st), c);
        end
        if x
            cp(st) = x;
        else
            if ci == 0
                st = k + 1;
            end
            last = ci;
            k = k + 1;
            cp(k) = c;
        end
    end
    cp = cp(1:k);
end
s = char(to_utf16_(cp));
end

function x = compose_(T, a, b)
% primary composite of the pair (a, b), or 0
x = 0;
if a >= 4352 && a < 4371 && b >= 4449 && b < 4470            % L + V
    x = 44032 + ((a - 4352) * 21 + (b - 4449)) * 28;
elseif a >= 44032 && a <= 55203 && mod(a - 44032, 28) == 0 && ...
       b > 4519 && b < 4547                                  % LV + T
    x = a + b - 4519;
elseif isKey(T.comp, a * 2097152 + b)
    x = T.comp(a * 2097152 + b);
end
end

function cp = to_cp_(u)
% UTF-16 code units -> code points (a lone surrogate is kept)
h = find(u(1:end - 1) >= 55296 & u(1:end - 1) <= 56319 & ...
         u(2:end) >= 56320 & u(2:end) <= 57343);
if isempty(h)
    cp = u;
    return
end
u(h) = (u(h) - 55296) * 1024 + (u(h + 1) - 56320) + 65536;
u(h + 1) = [];
cp = u;
end

function u = to_utf16_(cp)
% code points -> UTF-16 code units
b = find(cp > 65535);
if isempty(b)
    u = cp;
    return
end
u = zeros(1, numel(cp) + numel(b));
j = 0;
for c = cp
    if c > 65535
        c = c - 65536;
        u(j + 1:j + 2) = [55296 + floor(c / 1024), 56320 + mod(c, 1024)];
        j = j + 2;
    else
        j = j + 1;
        u(j) = c;
    end
end
end

function T = tables_()
% the tables of nfc_data.txt, read once
persistent P
if isempty(P)
    txt = fileread(fullfile(fileparts(mfilename('fullpath')), ...
                            'nfc_data.txt'));
    lines = regexp(txt, '\n', 'split');
    lines = lines(~cellfun('isempty', lines) & ~strncmp(lines, '#', 1));
    i = 1;
    D = struct();
    while i <= numel(lines)
        h = regexp(lines{i}, '^(\w+) (\d+) (\d+)$', 'tokens', 'once');
        r = str2double(h{2});
        c = str2double(h{3});
        v = sscanf(strjoin(lines(i + 1:i + r), ' '), '%f');
        D.(h{1}) = reshape(v, c, r)';
        i = i + r + 1;
    end
    N = 1114112;
    P.ccc = sparse(N, 1);
    for r = 1:size(D.ccc, 1)
        P.ccc(D.ccc(r, 1) + 1:D.ccc(r, 2) + 1) = D.ccc(r, 3);
    end
    P.dec = D.dec(:, 2:5);
    P.dec_row = sparse(D.dec(:, 1) + 1, 1, 1:size(D.dec, 1), N, 1);
    P.comp = containers.Map(D.comp(:, 1) * 2097152 + D.comp(:, 2), ...
                            num2cell(D.comp(:, 3)));
    P.unsafe = false(N, 1);
    for r = 1:size(D.unsafe, 1)
        P.unsafe(D.unsafe(r, 1) + 1:D.unsafe(r, 2) + 1) = true;
    end
end
T = P;
end
% an extra line to even the total number
