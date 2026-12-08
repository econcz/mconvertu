function tf = utf8ok_(b)
% UTF8OK_ True if the bytes B (a vector of uint8, double, or char) are
%   valid UTF-8: each character in its shortest form, and no surrogate
%   (U+D800-U+DFFF) and nothing above U+10FFFF (RFC 3629). In Octave, text
%   is UTF-8 bytes, so this is also the test of Octave text.
b = reshape(double(b), 1, []);
tf = true;
if all(b < 128)
    return
end
% the lead bytes, the length of each sequence, and the continuation bytes
c = b > 127 & b < 192;
n = zeros(size(b));
n(b < 128) = 1;
n(b > 193 & b < 224) = 2;
n(b > 223 & b < 240) = 3;
n(b > 239 & b < 245) = 4;
s = find(~c);
if isempty(s) || s(1) ~= 1 || any(n(s) == 0) || ...
   any(diff([s, numel(b) + 1]) ~= n(s))
    tf = false;
    return
end
% the second byte of E0, ED, F0, and F4 (overlong forms, surrogates, and
% code points above U+10FFFF)
k = s(b(s) == 224 | b(s) == 237 | b(s) == 240 | b(s) == 244);
x = b(k);
y = b(k + 1);
tf = ~any((x == 224 & y < 160) | (x == 237 & y > 159) | ...
          (x == 240 & y < 144) | (x == 244 & y > 143));
end
% an extra line to even the total number
