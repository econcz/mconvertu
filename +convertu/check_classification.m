function ok = check_classification(x)
%CHECK_CLASSIFICATION Validate a classification.
%   OK = convertu.check_classification(X) returns true if X is a valid
%   classification, e.g., one decoded with jsondecode() (see below for
%   reading a file), and throws an error
%   with the identifier convertu:error otherwise, as check_classification()
%   does in pyconvertu, rconvertu, and ConvertU.jl. convertu.cconv checks
%   its 'data' with this function, so the rules and the messages are the
%   same.
%
%   Syntax:
%
%     ok = convertu.check_classification(x)
%
%   Two layouts are accepted:
%   - a cell array of records with one struct with the field metadata and
%     one struct with the field sources (the layout of a classification
%     file, such as the bundled classification.json, as jsondecode()
%     reads it); elements that are not objects are allowed
%     (convertu.cconv ignores them and leaves them out of a written file),
%     and a struct array is read as a cell array of its elements;
%   - a scalar struct with the fields records, metadata, and sources; a
%     record cannot have a field metadata or sources, which would make it
%     a wrapper in the layout of a file, and records that are not objects
%     are allowed (ignored and left out of a written file).
%   An object is a scalar struct or a containers.Map with char keys,
%   which counts as a struct everywhere: as the struct of the second
%   layout, as an element of the first (with a key metadata or sources,
%   it is that wrapper), as a record (its regex counts), as metadata, and
%   as the value of a field. A containers.Map with other keys is not an
%   object.
%
%   Checks:
%
%   The checks are made in this order, and the first that fails throws
%   its message:
%     `data` must be a cell array or a struct
%     a struct `data` needs the fields `records`, `metadata`, and `sources`
%     exactly one `metadata`
%     exactly one `sources`
%     `metadata` must be a non-empty struct
%     `sources` must be a non-empty array of strings
%     need at least one record
%     a record cannot have a `metadata` or `sources` key
%     at least one record needs non-empty `regex`
%   The field names are compared exactly, and a field whose value is []
%   (a JSON null) is present and fails a later check. metadata must be a
%   non-empty struct (or a non-empty n-by-2 cell array {key, value}, or a
%   non-empty containers.Map with char keys); sources a non-empty array
%   of strings: a cell array of char, a string array, or a single char
%   row vector; records a non-empty struct array or cell array, of which
%   no record may have a field metadata or sources and at least one
%   record must have a non-empty regex. No other fields are enforced.
%
%   The checks are structural: they do not show that a file was decoded
%   correctly, that the patterns compile or can be reached, that an input
%   matches one record only, or that a classification survives a replay
%   of 'dump' unchanged. Classification files are UTF-8: read a file as
%   bytes and decode them with native2unicode(BYTES, 'UTF-8') before
%   jsondecode() (as in the example). fileread, also with 'Encoding',
%   'UTF-8', replaces a character outside the Basic Multilingual Plane
%   (e.g., U+1F600) with U+001A in R2025b and R2026b, and the default
%   encoding can change other characters. convertu.cconv('json_file', ...)
%   reads files as UTF-8 and rejects a file that is not valid UTF-8.
%
%   JSON objects and arrays:
%
%   jsondecode() reads a JSON object and a JSON array that holds one
%   object as the same value, a 1-by-1 struct. After jsondecode(), three
%   inputs that the other versions reject are therefore accepted: an
%   object given as records ("records": {"regex": ...}), read as one
%   record; an array that holds one record, as an element of the layout
%   of a file, read as that record; and an array that holds one object,
%   given as metadata ("metadata": [{...}]). They cannot be told apart
%   from valid input. Other JSON arrays given as metadata, and JSON
%   objects given as sources, are errors, as in the other versions. Files
%   read by convertu.cconv('json_file', ...) are not affected: its own
%   JSON reader keeps arrays as cell arrays.
%
%   Example:
%     f = fullfile(fileparts(which('convertu.cconv')), 'classification.json');
%     fid = fopen(f);
%     txt = native2unicode(fread(fid, Inf, '*uint8')', 'UTF-8');
%     fclose(fid);
%     convertu.check_classification(jsondecode(txt))
%
%   See also convertu.cconv.
md = [];
src = [];
records = [];
if isobj_(x)
    % shape B: a scalar struct (or a containers.Map with char keys) with
    % records, metadata, and sources
    if ~(has_(x, 'records') && has_(x, 'metadata') && has_(x, 'sources'))
        fail_(['a struct `data` needs the fields `records`, ' ...
               '`metadata`, and `sources`']);
    end
    md = get_(x, 'metadata');
    src = get_(x, 'sources');
    records = get_(x, 'records');
else
    % shape A: the wrappers inside a cell array (or a struct array); an
    % object with a metadata or sources key is that wrapper
    if isstruct(x)
        x = num2cell(x);
    end
    if ~iscell(x) || ~(isvector(x) || isempty(x))
        fail_('`data` must be a cell array or a struct');
    end
    i_meta = find(cellfun(@(d) has_(d, 'metadata'), x));
    i_src = find(cellfun(@(d) has_(d, 'sources'), x));
    if numel(i_meta) ~= 1
        fail_('exactly one `metadata`');
    end
    if numel(i_src) ~= 1
        fail_('exactly one `sources`');
    end
    md = get_(x{i_meta}, 'metadata');
    src = get_(x{i_src}, 'sources');
    records = x(setdiff(1:numel(x), [i_meta, i_src]));
end
% type checks (no enforced fields)
if ~((isstruct(md) && isscalar(md) && ~isempty(fieldnames(md))) || ...
     (iscell(md) && size(md, 2) == 2 && size(md, 1) > 0 && ...
      all(cellfun(@istext_, md(:, 1)))) || ...
     (isobj_(md) && ~isstruct(md) && md.Count > 0))
    fail_('`metadata` must be a non-empty struct');
end
if ~(ischar(src) && (isrow(src) || isempty(src))) && ...
   ~(isstring(src) && ~isempty(src) && ~any(ismissing(src(:)))) && ...
   ~(iscell(src) && ~isempty(src) && all(cellfun(@istext_, src(:))))
    fail_('`sources` must be a non-empty array of strings');
end
if isstruct(records)
    records = num2cell(records);
end
if ~iscell(records) || isempty(records)
    fail_('need at least one record');
end
if any(cellfun(@wrapper_, records(:)))
    fail_('a record cannot have a `metadata` or `sources` key');
end
if ~any(cellfun(@hasregex_, records(:)))
    fail_('at least one record needs non-empty `regex`');
end
ok = true;
end

function tf = isobj_(d)
% a JSON object: a scalar struct or a containers.Map with char keys (a
% Map with other keys is not an object)
tf = (isstruct(d) && isscalar(d)) || ...
     (isa(d, 'containers.Map') && strcmp(d.KeyType, 'char'));
end

function tf = has_(d, k)
% an object with the key K (a field of a struct, a key of a Map)
tf = (isstruct(d) && isscalar(d) && isfield(d, k)) || ...
     (isobj_(d) && ~isstruct(d) && isKey(d, k));
end

function x = get_(d, k)
% the value of the key K of an object
if isstruct(d)
    x = d.(k);
else
    x = d(k);
end
end

function tf = wrapper_(d)
% a record with a metadata or sources key, which would be a wrapper in the
% layout of a file; in shape A, the records never have one
tf = has_(d, 'metadata') || has_(d, 'sources');
end

function tf = istext_(s)
tf = (ischar(s) && (isrow(s) || isempty(s))) || ...
     (isstring(s) && isscalar(s) && ~ismissing(s));
end

function tf = hasregex_(d)
% a non-empty char row vector or string scalar (char, not strlength, which
% Octave does not have)
tf = has_(d, 'regex') && istext_(get_(d, 'regex')) && ...
     ~isempty(char(get_(d, 'regex')));
end

function fail_(msg)
error('convertu:error', '%s', msg);
end
% an extra line to even the total number
