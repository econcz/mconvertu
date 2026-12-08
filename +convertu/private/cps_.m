function cp = cps_(s)
% CPS_ The code points of a char row vector, as a double row vector.
%   CP = CPS_(S) reads MATLAB text as UTF-16, so a surrogate pair gives one
%   code point and a lone surrogate is kept, and Octave text as UTF-8
%   bytes, so each sequence of bytes gives one code point (also the three
%   bytes of a surrogate, as the JSON reader writes a lone \uD800). In
%   Octave, S must be valid UTF-8 (utf8ok_) up to such surrogates.
u = double(s);
if ~is_octave_()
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
    return
end
if all(u < 128)
    cp = u;
    return
end
% UTF-8 bytes -> code points: a lead byte and its continuation bytes
b = find(u < 128 | u > 191);
n = diff([b, numel(u) + 1]);
cp = u(b);
lead = [0, 192, 224, 240];
for m = 2:4
    j = b(n == m);
    if isempty(j)
        continue
    end
    v = u(j) - lead(m);
    for i = 1:m - 1
        v = v * 64 + u(j + i) - 128;
    end
    cp(n == m) = v;
end
end
