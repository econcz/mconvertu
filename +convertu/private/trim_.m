function s = trim_(s)
% TRIM_ Remove from both ends of a char row vector the characters that
%   Python's str.strip() removes (str.isspace()): U+0009-U+000D,
%   U+001C-U+0020, U+0085, U+00A0, U+1680, U+2000-U+200A, U+2028, U+2029,
%   U+202F, U+205F, and U+3000. In Octave, S is UTF-8 and is cut at the
%   bytes where its first and last kept characters begin and end.
persistent SP
if isempty(SP)
    SP = false(1, 65536);
    SP(1 + [9:13, 28:32, 133, 160, 5760, 8192:8202, 8232, 8233, 8239, ...
            8287, 12288]) = true;
end
if isempty(s)
    return
end
if any(s > 127) && is_octave_()
    % the code points (none above U+FFFF is a space) and their first bytes
    b = find(s < 128 | s > 191);
    keep = find(~SP(min(cps_(s), 65535) + 1));
    if isempty(keep)
        s = s([]);
    else
        e = [b(2:end) - 1, numel(s)];
        s = s(b(keep(1)):e(keep(end)));
    end
    return
end
keep = find(~SP(double(s) + 1));
if isempty(keep)
    s = s([]);
else
    s = s(keep(1):keep(end));
end
end
