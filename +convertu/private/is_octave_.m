function tf = is_octave_()
% IS_OCTAVE_ True in GNU Octave, false in MATLAB (detected once).
%   The runtimes differ in their text: MATLAB stores a char as a UTF-16
%   code unit, Octave as a byte of UTF-8. The helpers branch on this flag
%   only where the two must differ (text as code points, the JSON escapes,
%   and the file calls of a safe write); all else is one code path.
persistent T
if isempty(T)
    T = exist('OCTAVE_VERSION', 'builtin') == 5;
end
tf = T;
end
