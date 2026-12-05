function a = to_internal_(data)
% TO_INTERNAL_ A classification given as DATA (checked by
%   convertu.check_classification) as a top-level array in the internal
%   JSON form, the layout of the bundled classification.json: a cell row
%   of record objects followed (shape B: a scalar struct, or a
%   containers.Map with char keys) by {"metadata": ...} and
%   {"sources": [...]}; shape A (a cell array, or a struct array read as a
%   cell array of its elements) keeps the order of its elements. An object
%   is a scalar struct or a containers.Map with char keys (whose keys are
%   sorted). Elements (and records) that are not objects are left out:
%   cconv ignores them, and the writer does not write them. A complex
%   number is an error (convertu:error), also when only converting.
if isobj_(data)
    r = get_(data, 'records');
    if isstruct(r)
        r = num2cell(r);
    end
    r = r(:)';
    r = r(cellfun(@isobj_, r));
    a = [cellfun(@val_, r, 'UniformOutput', false), ...
         {obj_({'metadata'}, {meta_(get_(data, 'metadata'))}), ...
          obj_({'sources'}, {src_(get_(data, 'sources'))})}];
else
    if isstruct(data)
        data = num2cell(data);
    end
    data = data(:)';
    data = data(cellfun(@isobj_, data));
    a = cellfun(@elem_, data, 'UniformOutput', false);
end
end

function o = obj_(k, v)
o = struct('k', {k}, 'v', {v});
end

function tf = isobj_(d)
% an element that val_ makes a JSON object: a scalar struct or a
% containers.Map with char keys (a Map with other keys is not an object)
tf = (isstruct(d) && isscalar(d)) || ...
     (isa(d, 'containers.Map') && strcmp(d.KeyType, 'char'));
end

function x = get_(d, k)
% the value of the key K of an object
if isstruct(d)
    x = d.(k);
else
    x = d(k);
end
end

function [k, v] = kv_(d)
% the keys and values of an object, in their order (a Map's are sorted)
if isstruct(d)
    k = fieldnames(d)';
    v = struct2cell(d)';
else
    k = keys(d);
    v = values(d);
end
end

function o = elem_(d)
% an element of shape A: metadata as meta_ gives it and sources always as
% an array, also in an element that holds both; the wrapper key first
% (metadata, else sources), then the other keys in their order
[k, v] = kv_(d);
o = obj_(k, cell(size(k)));
for j = 1:numel(k)
    if strcmp(k{j}, 'metadata')
        o.v{j} = meta_(v{j});
    elseif strcmp(k{j}, 'sources')
        o.v{j} = src_(v{j});
    else
        o.v{j} = val_(v{j});
    end
end
i = [find(strcmp(k, 'metadata'), 1), find(strcmp(k, 'sources'), 1)];
if ~isempty(i)
    p = [i(1), setdiff(1:numel(k), i(1), 'stable')];
    o.k = o.k(p);
    o.v = o.v(p);
end
end

function o = meta_(m)
% metadata: a struct, an n-by-2 cell array {key, value}, or a
% containers.Map with char keys
if iscell(m)
    o = obj_(cellfun(@char, m(:, 1)', 'UniformOutput', false), ...
             cellfun(@val_, m(:, 2)', 'UniformOutput', false));
else
    o = val_(m);
end
end

function a = src_(s)
% sources: always an array of strings
if ischar(s)
    a = {s};
elseif isstring(s)
    a = cellstr(s(:)');
else
    a = cellfun(@char, s(:)', 'UniformOutput', false);
end
end

function x = val_(v)
% a MATLAB value in the internal JSON form
if isnumeric(v) && ~isreal(v)
    error('convertu:error', 'complex numbers are not valid JSON');
elseif isobj_(v)
    [k, w] = kv_(v);
    x = obj_(k, cellfun(@val_, w, 'UniformOutput', false));
elseif isstruct(v)
    x = arrayfun(@val_, v(:)', 'UniformOutput', false);
elseif iscell(v)
    x = cellfun(@val_, v(:)', 'UniformOutput', false);
elseif ischar(v) && (isrow(v) || isempty(v))
    x = v;
elseif isstring(v) && isscalar(v)
    if ismissing(v)
        x = [];
    else
        x = char(v);
    end
elseif isstring(v)
    x = arrayfun(@val_, v(:)', 'UniformOutput', false);
elseif (islogical(v) || isnumeric(v)) && isscalar(v)
    if islogical(v)
        x = v;
    else
        x = double(v);
    end
elseif isnumeric(v) && isempty(v)
    x = [];
elseif islogical(v) || isnumeric(v)
    x = num2cell(double(v(:)'));
    if islogical(v)
        x = num2cell(v(:)');
    end
elseif isa(v, 'containers.Map')
    error('convertu:error', ['a value of class containers.Map with ' ...
          'KeyType %s cannot be written as JSON'], v.KeyType);
else
    error('convertu:error', ...
          'a value of class %s cannot be written as JSON', class(v));
end
end
