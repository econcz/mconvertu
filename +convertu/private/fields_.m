function f = fields_(k)
% FIELDS_ Keys made valid and unique field names, as MATLAB makes them.
%   F = FIELDS_(K) is matlab.lang.makeUniqueStrings(
%   matlab.lang.makeValidName(K)) for a cell array of char K. Octave's
%   makeValidName replaces each byte of a non-ASCII character and keeps a
%   leading underscore; in Octave, a non-ASCII character is therefore
%   replaced first by one character that is not valid in a name (one
%   underscore in the result, as in MATLAB), and a name that begins with an
%   underscore gets the prefix x, as in MATLAB.
if is_octave_()
    for j = 1:numel(k)
        s = k{j};
        s(s > 191) = '#';                          % first byte of a character
        s(s > 127) = [];                           % the bytes that follow
        k{j} = s;
    end
    k = matlab.lang.makeValidName(k);
    u = strncmp(k, '_', 1);
    k(u) = strcat('x', k(u));
else
    k = matlab.lang.makeValidName(k);
end
f = matlab.lang.makeUniqueStrings(k);
end
