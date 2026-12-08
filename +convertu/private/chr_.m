function s = chr_(cp)
% CHR_ A char row vector of code points, the inverse of cps_.
%   S = CHR_(CP) writes the code points CP as MATLAB text, in UTF-16 (a
%   code point above U+FFFF as a surrogate pair), or as Octave text, in
%   UTF-8 bytes (a surrogate, which only a lone \uD800 of a JSON string
%   gives, as its three bytes, which are not valid UTF-8).
if ~is_octave_()
    % code points -> UTF-16 code units
    b = find(cp > 65535);
    if isempty(b)
        s = char(cp);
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
    s = char(u);
    return
end
cp = reshape(double(cp), 1, []);
if all(cp < 128)
    s = char(cp);
    return
end
% code points -> UTF-8 bytes: 1 to 4 bytes each, from the first byte
n = 1 + (cp > 127) + (cp > 2047) + (cp > 65535);
e = cumsum(n);
b = zeros(1, e(end));
lead = [0, 192, 224, 240];
for m = 1:4
    k = n == m;
    if ~any(k)
        continue
    end
    c = cp(k);
    j = e(k);
    for i = 0:m - 2
        b(j - i) = 128 + mod(c, 64);
        c = floor(c / 64);
    end
    b(j - m + 1) = lead(m) + c;
end
s = char(b);
end
% an extra line to even the total number
