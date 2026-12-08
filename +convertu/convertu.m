function out = convertu(varargin)
%CONVERTU Alias of convertu.cconv.
%   OUT = convertu.convertu(...) is convertu.cconv(...), with the same
%   options and output, as convertu() is an alias of cconv() in
%   pyconvertu, rconvertu, and ConvertU.jl. HELP CONVERTU lists the
%   functions of the namespace; after import convertu.*, it shows this
%   text, the overview of mconvertu.
%
%   mconvertu - From/to Classification Converter for MATLAB
%   Version 1.1.0 (R2025b) 08-Dec-2026
%
%   mconvertu converts text into a target classification with a JSON
%   mapping of regular expressions: e.g., country names in English or
%   French and ISO 3166-1 alpha-2, alpha-3, or numeric codes into any of
%   these or into the names in Czech, Russian, or Chinese. It corresponds
%   to pyconvertu 1.2.0 (Python), rconvertu 1.2.0 (R), ConvertU.jl 1.0.0
%   (Julia), and Stata's pyconvertu 1.4.2 and cconv 1.1.3. The same
%   package runs in GNU Octave 11 (see GNU Octave in convertu.cconv).
%
%   Conversion
%     convertu.cconv                - Convert text into a target
%                                     classification.
%     convertu.convertu             - Alias of cconv (this function).
%
%   Validation
%     convertu.check_classification - Validate a classification.
%
%   Data
%     classification.json - The bundled classification: ISO 3166-1, 250
%                           countries and territories with alpha-2,
%                           alpha-3, and numeric codes and names in
%                           English, French, Czech, Russian, and Chinese,
%                           the default classification of all versions.
%
%   Call the functions as convertu.cconv(...), or import convertu.* and
%   call cconv(...) (MATLAB only). See the README for examples.
%
%   Syntax:
%
%     out = convertu.convertu('to', FIELD, 'text', TEXT, ...)
%
%   Example:
%     convertu.convertu('to', 'iso3', 'text', {'Czechia', 'Slovaquie'})
%
%   See also convertu.cconv, convertu.check_classification.
out = convertu.cconv(varargin{:});
end
% an extra line to even the total number
