function s = trim_(s)
% TRIM_ Remove from both ends of a char row vector the characters that
%   Python's str.strip() removes (str.isspace()): U+0009-U+000D,
%   U+001C-U+0020, U+0085, U+00A0, U+1680, U+2000-U+200A, U+2028, U+2029,
%   U+202F, U+205F, and U+3000.
persistent SP
if isempty(SP)
    SP = false(1, 65536);
    SP(1 + [9:13, 28:32, 133, 160, 5760, 8192:8202, 8232, 8233, 8239, ...
            8287, 12288]) = true;
end
if isempty(s)
    return
end
keep = find(~SP(double(s) + 1));
if isempty(keep)
    s = s([]);
else
    s = s(keep(1):keep(end));
end
end
% an extra line to even the total number
