function out = cconv(varargin)
%CCONV Convert text into a target classification with a JSON mapping.
%   OUT = convertu.cconv('to', FIELD, 'text', TEXT) converts each string
%   of TEXT into the field FIELD of the first record of the classification
%   whose regular expression matches it: e.g., country names in English or
%   French and ISO 3166-1 codes into any of these codes or into the names
%   in Czech, Russian, or Chinese. convertu.cconv('info', true) and
%   convertu.cconv('dump', true) return the metadata and sources or the
%   records of the classification instead. convertu.convertu is an alias.
%
%   Syntax:
%
%     out  = convertu.cconv('to', FIELD, 'text', TEXT)
%     out  = convertu.cconv('json_file', FILE, 'to', FIELD, 'text', TEXT)
%     out  = convertu.cconv('data', DATA, 'to', FIELD, 'text', TEXT)
%     info = convertu.cconv('info', true)
%     recs = convertu.cconv('dump', true)
%     file = convertu.cconv('data', DATA, 'json_file', FILE)
%
%   The options are name-value pairs (names in any case; name=value
%   syntax works too) and correspond by name to the arguments of cconv()
%   in the Python package pyconvertu, the R package rconvertu, and the
%   Julia package ConvertU.jl. After import convertu.*, the function can
%   be called as cconv(...).
%
%   Matching:
%
%   Each string of TEXT is converted in four steps:
%   (1) Clean copy: the string is put into Unicode normalization form C
%       (NFC) and stripped of leading and trailing whitespace (the
%       characters Python's str.strip() removes), so decomposed accents
%       (e.g., e followed by U+0301) and padding give the same result as
%       the composed, trimmed text.
%   (2) Patterns: the regular expressions are Python re patterns, which
%       are translated for MATLAB's REGEXP once, when the classification
%       is read (see Regular Expressions in the README), and matched
%       case-insensitively, with '.' not matching a newline and without a
%       multiline flag, so ^ and $ anchor the whole string. A pattern that
%       Python rejects or that does not compile after the translation is
%       skipped.
%   (3) First match wins: the records that have the field FIELD are tried
%       in the order of the file, and the value of FIELD in the first
%       record whose pattern matches is returned (the input itself if
%       that value is null). A match that consumes no characters counts,
%       as in Python: e.g., the pattern (?=a) matches the input 'a'.
%   (4) Unmatched input: a string that matches nothing is returned
%       unchanged, not normalized or trimmed.
%
%   Options:
%
%     'data' : struct or cell array, default = []
%       A classification supplied directly, in either layout accepted by
%       convertu.check_classification, and checked by it (with its
%       messages): a cell array in the layout of a classification file
%       (the records, a struct with the field metadata, and a struct with
%       the field sources, as jsondecode() reads the file), or a scalar
%       struct with the fields records (a struct array or a cell array of
%       structs), metadata (a struct, or an n-by-2 cell array {key,
%       description}, as 'info' returns it), and sources (a cell array of
%       char, a string array, or one char row vector). A struct is used as
%       its records followed by {"metadata": ...} and {"sources": [...]},
%       which is what 'info' and 'dump' return and what 'json_file'
%       writes, so a record cannot have a field metadata or sources. A
%       containers.Map with char keys counts as a scalar struct
%       everywhere (its keys are written in sorted order); elements of
%       the cell array, and records, that are not objects (scalar structs
%       or such Maps) are ignored and left out of a written file. Without
%       'json_file', it is used for the conversion; with 'json_file', it
%       is written to that file, and the file name is returned. Only []
%       counts as not given: any other value, also an empty one such as
%       {}, is checked.
%
%     'json_file' : char or string, default = the bundled file
%       Path of a classification JSON file (a leading ~ is the home
%       folder); +convertu/classification.json by default. Read when
%       'data' is not supplied. The file must be UTF-8 (a byte order mark
%       is skipped) and must not contain NaN or Infinity, which are not
%       JSON; a key repeated in a record keeps its last value. The file is
%       read on every call; the parsed classification is cached by path
%       and reused until the file's contents change.
%
%     'info' : logical, default = false
%       Return a struct with the fields metadata, an n-by-2 cell array
%       {key, description} with the keys exactly as in the file (e.g.,
%       '* (Footnotes)'), and sources, a cell array of char. No
%       conversion. true, false, 1, and 0 are accepted.
%
%     'dump' : logical, default = false
%       Return the records (without the metadata and sources entries) as
%       a column struct array: one field per key, made a valid field name
%       with matlab.lang.makeValidName, and [] where a record lacks the
%       key. No conversion. true, false, 1, and 0 are accepted. The struct
%       array is not a lossless copy. Used as 'data', it gives every record
%       every key, with [] (written and read as null) where a record lacked
%       one, so a record that was skipped for a missing field now takes
%       the inputs it matches and returns them unchanged; a key that is not
%       a valid name is written under its new name. To keep a
%       classification exactly, keep its file, or pass a cell array of
%       records that have their own fields only (see The Classification
%       Format in the README). The bundled file is written back byte for
%       byte.
%
%     'to' : char or string
%       The field to return from the matched record, e.g., 'iso3': a
%       non-empty char row vector or string scalar, required unless
%       'info' or 'dump' is set or 'data' is written to 'json_file'.
%       Records without this field are skipped; if no record has it, the
%       text is returned unchanged.
%
%     'text' : char, string array, or cell array of char, default = {}
%       The text to convert, with the result in the same form: a char row
%       vector gives the value of the field (or the input if nothing
%       matches), a cell array gives a cell array of the same size, and a
%       string array gives a string array of the same size, with a number
%       as a string; [] gives {}. Missing values are kept at their place:
%       a missing string in a string array, and [] or a missing value
%       (<missing>) in a cell array.
%
%   Output:
%
%   With 'info' or 'dump', a struct or a struct array; with 'data' and
%   'json_file', the file name; otherwise the converted text. The value
%   of the field is returned as stored in the file: a JSON string as char,
%   a number as double, and true or false as logical (in a string array,
%   every value as a string); a JSON null returns the input. JSON numbers
%   are doubles: integers beyond 2^53 may be rounded, and negative zero is
%   written as 0.
%
%   With 'data' and 'json_file', the file is written as Python's
%   json.dump(..., ensure_ascii=False, indent=2) writes it: a struct as its
%   records, followed by {"metadata": {...}} and {"sources": [...]}; a cell
%   array as its elements, in their order; and sources always as an
%   array, also in an element that holds both metadata and sources.
%   Elements and records that are not objects are left out. The complete
%   text is built first, so a value that cannot be written (e.g., a
%   function handle, a complex number, text with an unpaired surrogate, or
%   NaN, Inf, or -Inf, which are not JSON) throws an error before anything
%   is written. The text is then written to a new temporary file in the
%   same folder (.NAME.RANDOM.tmp, with the first 50 characters of the
%   name), created only if no file has that name (an existing file is
%   never opened), and readable by the user only while it holds the text
%   if it replaces a file; it is closed and renamed over the file, which
%   is atomic with Java. A symbolic link is written through (followed one
%   link at a time, up to 40, with its text as written): the file it
%   points to is replaced, and the link stays a link. A read-only file is
%   refused, and an existing file keeps its permission bits (read, write,
%   and execute for the user, the group, and others). If writing, closing,
%   or renaming fails, the temporary file is removed, and an existing file
%   is left unchanged (or no file is created). A path in a folder under
%   /dev or /proc, e.g., /dev/stdout or /dev/null (also through a link),
%   and a named pipe, which cannot be replaced, are written directly.
%   Without Java (matlab -nojvm), the rename is not atomic, a link is
%   resolved by isSymbolicLink as a whole and refused if it cannot be, and
%   a named pipe is refused (see MATLAB-Specific Differences in the
%   README). The bundled file read with 'info' and 'dump' is written back
%   byte for byte.
%
%   Errors:
%
%   An error with the identifier convertu:error is thrown for invalid
%   options, for a 'data' that convertu.check_classification rejects (with
%   its message), for files that cannot be read, that are not valid UTF-8
%   ('Invalid JSON in FILE: not valid UTF-8') or not valid JSON (e.g.,
%   'Invalid JSON in FILE: NaN is not valid JSON'), or that are not a JSON
%   array, and for files that cannot be written ('Unable to write to FILE:
%   REASON', e.g., 'Permission denied', 'NaN and Infinity are not valid
%   JSON', or 'complex numbers are not valid JSON'). The messages for
%   the options are:
%     `info` must be true or false
%     `dump` must be true or false
%     `json_file` must be a file name
%     `to` must be a non-empty string
%     `text` must be a char row vector, a string array, or a cell array of char
%   (see Warnings and Troubleshooting in the README). An input that
%   matches nothing is not an error, and no warnings are issued.
%
%   Example:
%     % names into alpha-3 codes (a cell array gives a cell array)
%     convertu.cconv('to', 'iso3', 'text', {'Czech Republic', 'Slovakia'})
%     % a padded name into the French short name (a char gives a char)
%     convertu.cconv('to', 'name_fr', 'text', '  Afghanistan ')
%     % a string array gives a string array: "004", "", and "Atlantis"
%     import convertu.*
%     cconv(to="isoN", text=["AF" "Kosovo" "Atlantis"])
%
%   See also convertu.convertu, convertu.check_classification.
o = opts_(varargin);
if o.has.data
    convertu.check_classification(o.data);
    if o.has.json_file
        % the complete text first: a value that cannot be written leaves
        % an existing file unchanged
        f = path_(o.json_file);
        try
            bytes = utf8_(json_write_(to_internal_(o.data)));
        catch err
            fail_('Unable to write to %s: %s', f, err.message);
        end
        save_(f, bytes);
        out = f;
        return
    end
    cls = split_(to_internal_(o.data));
else
    if o.has.json_file
        f = path_(o.json_file);
    else
        f = fullfile(fileparts(mfilename('fullpath')), 'classification.json');
    end
    cls = load_(f);
end

% return metadata/sources or the records
if o.info
    md = cell(0, 2);
    src = cell(0, 1);
    for j = 1:numel(cls.meta)
        w = cls.meta{j};
        for i = 1:numel(w.k)
            x = w.v{i};
            if strcmp(w.k{i}, 'metadata') && isstruct(x)
                md = [md; x.k(:), cellfun(@to_public_, x.v(:), ...
                                          'UniformOutput', false)];  %#ok<AGROW>
            elseif strcmp(w.k{i}, 'sources') && iscell(x)
                src = [src; cellfun(@to_public_, x(:), ...
                                    'UniformOutput', false)];        %#ok<AGROW>
            elseif strcmp(w.k{i}, 'sources') && ischar(x)
                src{end + 1, 1} = x;                                %#ok<AGROW>
            end
        end
    end
    out = struct('metadata', {md}, 'sources', {src});
    return
end
if o.dump
    out = dump_(cls.records);
    return
end

% check the arguments
if ~(ischar(o.to) && isrow(o.to)) && ~(isstring(o.to) && isscalar(o.to) ...
                                       && ~ismissing(o.to) && o.to ~= "")
    fail_('`to` must be a non-empty string');
end
to = char(o.to);
text = o.text;
if isnumeric(text) && isempty(text)
    text = {};
end
if ischar(text) && (isrow(text) || isempty(text))
    kind = 'char';
    items = {text};
    miss = false;
elseif isstring(text)
    kind = 'string';
    items = cellstr(text);
    miss = ismissing(text);
elseif iscell(text) && all(cellfun(@(s) istext_(s) || isnull_(s), text(:)))
    % [] and missing values are kept; the others are matched as char
    kind = 'cell';
    miss = cellfun(@isnull_, text);
    items = repmat({''}, size(text));
    items(~miss) = cellfun(@char, text(~miss), 'UniformOutput', false);
else
    fail_(['`text` must be a char row vector, a string array, or a ' ...
           'cell array of char']);
end

% match NFC without outer whitespace, as Python, R, Julia, and Stata do
t = cellfun(@(s) trim_(nfc_(s)), items, 'UniformOutput', false);
val = cell(size(items));
hit = false(size(items));
hit(miss) = true;                                  % a missing value stays
for j = 1:numel(cls.records)
    if isempty(cls.rx{j})
        continue
    end
    r = cls.records{j};
    v = r.v(strcmp(r.k, to));
    if isempty(v)
        continue
    end
    left = find(~hit);
    if isempty(left)
        break
    end
    % an empty match, e.g., of (?=a), counts, as in Python
    m = ~cellfun('isempty', regexp(t(left), cls.rx{j}, 'start', 'once', ...
                                   'ignorecase', 'dotexceptnewline', ...
                                   'emptymatch'));
    hit(left(m)) = true;
    val(left(m)) = {to_public_(v{end})};
end

% unmatched (and null) values return the input
res = items;
put = hit & ~miss & ~cellfun(@(x) isnumeric(x) && isempty(x), val);
res(put) = val(put);
switch kind
    case 'char'
        out = res{1};
    case 'cell'
        out = text;
        out(put) = res(put);
    case 'string'
        out = text;
        for i = find(put(:))'
            out(i) = string(res{i});
        end
end
end

function o = opts_(args)
names = {'data', 'json_file', 'info', 'dump', 'to', 'text'};
o = struct('data', [], 'json_file', '', 'info', false, 'dump', false, ...
           'to', '', 'text', {{}});
o.has = cell2struct(num2cell(false(1, numel(names))), names, 2);
if mod(numel(args), 2)
    fail_('options must be name-value pairs');
end
for i = 1:2:numel(args)
    k = args{i};
    if ~(ischar(k) && isrow(k)) && ~(isstring(k) && isscalar(k))
        fail_('option names must be text');
    end
    j = find(strcmpi(names, char(k)), 1);
    if isempty(j)
        fail_('unknown option ''%s''', char(k));
    end
    o.(names{j}) = args{i + 1};
    o.has.(names{j}) = true;
end
for k = {'info', 'dump'}
    v = o.(k{1});
    if ~((islogical(v) || isnumeric(v)) && isscalar(v) && ...
         (v == 0 || v == 1))
        fail_('`%s` must be true or false', k{1});
    end
    o.(k{1}) = logical(v);
end
% only [] (MATLAB's None) is not given; {} and other empty values are checked
o.has.data = o.has.data && ...
             ~(isa(o.data, 'double') && isequal(size(o.data), [0 0]));
if o.has.json_file
    j = o.json_file;
    if ~((ischar(j) && isrow(j)) || (isstring(j) && isscalar(j) && ...
         ~ismissing(j) && j ~= ""))
        fail_('`json_file` must be a file name');
    end
end
end

function f = path_(f)
f = char(f);
if strncmp(f, '~', 1)
    home = getenv('HOME');
    if isempty(home)
        home = getenv('USERPROFILE');
    end
    f = [home f(2:end)];
end
end

function cls = load_(f)
% read, parse, and split a classification file; the file is read on every
% call, and the parse is cached by path and reused while the bytes of the
% file are the same
persistent CACHE
if isempty(CACHE)
    CACHE = containers.Map();
end
d = dir(f);
if ~isfile(f) || numel(d) ~= 1
    fail_('Classification file not found: %s', f);
end
key = fullfile(d.folder, d.name);
[fid, msg] = fopen(f, 'r');
if fid < 0
    fail_('Unable to read %s: %s', f, msg);
end
bytes = reshape(fread(fid, Inf, '*uint8'), 1, []);
fclose(fid);
if isKey(CACHE, key)
    c = CACHE(key);
    if isequal(c.bytes, bytes)
        cls = c.cls;
        return
    end
end
% strict UTF-8: native2unicode replaces an invalid sequence with U+FFFD,
% which does not encode back to the same bytes
txt = native2unicode(bytes, 'UTF-8');
b = unicode2native(txt, 'UTF-8');
if numel(b) ~= numel(bytes) || any(b(:) ~= bytes(:))
    fail_('Invalid JSON in %s: not valid UTF-8', f);
end
if ~isempty(txt) && txt(1) == char(65279)          % byte order mark
    txt = txt(2:end);
end
try
    a = json_read_(txt);
catch err
    fail_('Invalid JSON in %s: %s', f, err.message);
end
if ~iscell(a)
    fail_('Mapping JSON must be a list of objects');
end
cls = split_(a);
CACHE(key) = struct('bytes', bytes, 'cls', cls);
end

function b = utf8_(s)
% UTF-8 bytes of a char row vector; an unpaired surrogate, which
% unicode2native would write as U+FFFD, is an error
u = double(s);
hi = u >= 55296 & u <= 56319;
lo = u >= 56320 & u <= 57343;
k = find((hi & ~[lo(2:end), false]) | (lo & ~[false, hi(1:end - 1)]), 1);
if ~isempty(k)
    error('convertu:error', ...
          'unpaired surrogate U+%04X cannot be encoded as UTF-8', u(k));
end
b = unicode2native(s, 'UTF-8');
end

function save_(f, bytes)
% write BYTES to the file F so that a failure leaves F unchanged: a
% symbolic link is followed (target_), and the bytes go to a new temporary
% file in the folder of the file it reaches (by the real path of that
% folder), created exclusively (temp_), and owner-only before the first
% byte if it replaces a file (private_); the file is written, closed,
% given the permission bits of an existing file, and renamed over it,
% atomically with Java (move_). An existing file that cannot be written
% to is refused before. After any failure, the temporary file is removed.
% A path in a folder under /dev or /proc (e.g., /dev/stdout or /dev/null)
% and a named pipe, which cannot be replaced, are written directly, with
% the same checks. The caller's lastwarn is kept, also after an error.
% For the tests, MCONVERTU_TEST_FAIL=write or =rename (environment)
% injects a failure after the bytes were written or before the rename
% (see hook_).
[w0, id0] = lastwarn();
back = onCleanup(@() lastwarn(w0, id0));            % also after an error
jvm = usejava('jvm');
a = f;
if ~abs_(a)
    a = [pwd filesep a];
end
[t, direct] = target_(f, a, jvm);
existed = false;
if ~direct
    [d, n, e] = fileparts(t);
    name = [n e];
    if isempty(name)                               % "" or a final /
        if isfile(d)
            fail_('Unable to write to %s: Not a directory', f);
        elseif isfolder(d)
            fail_('Unable to write to %s: Is a directory', f);
        end
        fail_('Unable to write to %s: No such file or directory', f);
    end
    [d, why] = real_(d, jvm);                      % the folder, resolved
    if isempty(d)
        fail_('Unable to write to %s: %s', f, why);
    end
    t = fullfile(d, name);
    direct = special_(f, t, jvm);
    if ~direct && (isfile(t) || isfolder(t))
        [fid, msg] = fopen(t, 'a');                % opened, not written to
        if fid < 0
            fail_('Unable to write to %s: %s', f, msg);
        end
        fclose(fid);
        existed = true;
    end
end
hook = getenv('MCONVERTU_TEST_FAIL');
lastwarn('');
tmp = '';
box = '';
fid = -1;
try
    if direct
        [fid, msg] = fopen(t, 'w');
    else
        [tmp, box] = temp_(d, name, jvm);
        if isempty(box)
            if existed
                private_(tmp);                     % before the first byte
            end
            [fid, msg] = fopen(tmp, 'w');          % created by temp_
        else
            [fid, msg] = fopen(tmp, 'w');          % new, in a private folder
        end
    end
    if fid < 0
        error('convertu:error', '%s', msg);
    end
    k = fwrite(fid, bytes, 'uint8');
    msg = ferror(fid);
    if strcmp(hook, 'write')
        hook_(tmp, 'write');
    end
    s = fclose(fid);
    fid = -1;
    w = lastwarn();
    if ~isempty(w)
        error('convertu:error', '%s', w);   % a warning is an error
    elseif k ~= numel(bytes) || ~isempty(msg) || s ~= 0
        if isempty(msg)
            msg = 'the file could not be written or closed';
        end
        error('convertu:error', '%s', msg);
    end
    if ~direct
        i = dir(tmp);
        if numel(i) ~= 1 || i.bytes ~= numel(bytes)
            error('convertu:error', 'the file was not written completely');
        end
        if existed
            perm_(t, tmp, jvm);
        end
        if strcmp(hook, 'rename')
            hook_(tmp, 'rename');
        end
        move_(tmp, t, jvm);
        tmp = '';                          %#ok<NASGU> renamed: nothing left
        try
            if ~isempty(box)
                rmdir(box);                        % empty now
            end
        catch
        end
    end
catch err
    try
        if fid >= 0
            fclose(fid);
        end
        if ~isempty(tmp) && isfile(tmp)
            r = recycle('off');
            delete(tmp);
            recycle(r);
        end
        if ~isempty(box) && isfolder(box)
            rmdir(box);
        end
    catch
    end
    fail_('Unable to write to %s: %s', f, reason_(err));
end
end

function [t, dev] = target_(f, t, jvm)
% the destination T (an absolute path) reached from F: a symbolic link is
% followed one hop at a time, up to 40 links, with its text as written (an
% absolute text replaces the path, a relative one is joined to the folder
% of the link, and nothing is normalized, so `..` and a final / are left
% to the OS); without Java, isSymbolicLink (R2024b or later) resolves a
% whole chain at once (on macOS up to 32 or 33 links), and a link that
% it cannot resolve is refused. DEV
% is true if the folder of the path, as given or after a hop, has a real
% path under /dev or /proc (e.g., /dev/stdout, /dev/fd/1, or
% /proc/self/fd/1): such a path is not followed further and is written
% directly
for hop = 1:41
    dev = devdir_(t, jvm);
    if dev || t(end) == '/' || t(end) == filesep
        return
    end
    if jvm
        try
            p = java.io.File(t).toPath();
            if ~java.nio.file.Files.isSymbolicLink(p)
                return
            end
            q = java.nio.file.Files.readSymbolicLink(p);
        catch err
            fail_('Unable to write to %s: %s', f, reason_(err));
        end
        u = char(q.toString());
        if ~q.isAbsolute()                         % joined as text
            u = [t(1:find(t == '/' | t == filesep, 1, 'last')) u];  %#ok<AGROW>
        end
    elseif ~exist('isSymbolicLink', 'builtin')     % before R2024b
        return
    else
        [link, to] = isSymbolicLink(t);
        if link && ~ismissing(to) && strcmp(char(to), t)
            fail_('Unable to write to %s: %s', f, ...  % over the limit of
                  'Too many levels of symbolic links');  % the system
        elseif link && ~ismissing(to)
            u = char(to);                          % the whole chain
        elseif link || (~isfile(t) && ~isfolder(t) && ~isempty(dir(t)))
            fail_('Unable to write to %s: %s', f, ['it is a symbolic ' ...
                  'link that cannot be resolved without Java']);
        else
            return
        end
    end
    if hop > 40
        fail_('Unable to write to %s: %s', f, ...
              'Too many levels of symbolic links');
    end
    t = u;
end
end

function tf = devdir_(t, jvm)
% true if the folder of the path T has a real path under /dev or /proc
i = find(t == '/' | t == filesep, 1, 'last');
tf = startsWith([real_(t(1:max(i - 1, 1)), jvm) '/'], {'/dev/', '/proc/'});
end

function [r, why] = real_(d, jvm)
% the real path of the folder D, or '' and the reason: with Java, from
% Path.toRealPath; without Java, the current folder after cd(D)
r = '';
why = '';
if jvm
    try
        r = char(java.io.File(d).toPath().toRealPath( ...
                 javaArray('java.nio.file.LinkOption', 0)).toString());
    catch err
        why = reason_(err);
    end
    return
end
w = warning('off', 'all');                         % e.g., shadowed names
try
    here = cd(d);
    r = pwd;
    cd(here);
catch
    if isfile(d)
        why = 'Not a directory';
    elseif isfolder(d)
        why = 'Permission denied';
    else
        why = 'No such file or directory';
    end
end
warning(w);
end

function tf = special_(f, t, jvm)
% true if T exists and is neither a regular file nor a folder, e.g., a
% named pipe, which cannot be replaced and is written directly; isfile is
% also true for such a path, so it is told apart with Java; without Java,
% a path that isfile takes but dir does not list as one file is refused
tf = false;
if jvm
    j = java.io.File(t);
    tf = j.exists() && ~j.isFile() && ~j.isDirectory();
elseif isfile(t) && numel(dir(t)) ~= 1
    fail_('Unable to write to %s: %s', f, ['not a regular file (a ' ...
          'named pipe is written only with Java)']);
end
end

function [tmp, box] = temp_(d, name, jvm)
% a new temporary file .NAME.RANDOM.tmp in the folder D, with NAME cut to
% its first 50 characters and RANDOM from tempname, created only if
% nothing of that name exists (else another name is tried; an existing
% file is never opened): with Java, by File.createNewFile, with the mode of
% a new file; without Java, mkdir creates a private folder of that name,
% BOX (owner-only with filePermissions, R2025a or later), and the
% temporary file is NAME in it
box = '';
h = name(cumsum(~(name >= 56320 & name <= 57343)) <= 50);   % whole pairs
for k = 1:100
    [~, r] = fileparts(tempname);
    if k > 1
        r = sprintf('%s_%d', r, k);                % also if tempname repeats
    end
    tmp = fullfile(d, ['.' h '.' r '.tmp']);
    if jvm
        if java.io.File(tmp).createNewFile()       % false if it exists
            return
        end
    else
        [ok, msg, id] = mkdir(tmp);
        if ok && isempty(id)
            box = tmp;
            tmp = fullfile(box, name);
            try
                m = mode_(box);
                if ~isempty(m)
                    chmod_(box, [m(1:3) '------']);
                end
            catch err
                rmdir(box);
                rethrow(err);
            end
            return
        elseif ~any(strcmp(id, {'MATLAB:MKDIR:DirectoryExists', ...
                                'MATLAB:MKDIR:ExistsAsFile'}))
            error('convertu:error', '%s', msg);
        end
    end
end
error('convertu:error', 'File exists');
end

function private_(f)
% the new, empty file F made owner-only (rw-------) with Java, before the
% first byte is written
j = java.io.File(f);
if isunix && ~(j.setReadable(false, false) && j.setWritable(false, false) ...
               && j.setReadable(true, true) && j.setWritable(true, true))
    error('convertu:error', 'the permission bits could not be set');
end
end

function perm_(f, tmp, jvm)
% the permission bits of the file F (read, write, and execute for the
% user, the group, and others) given to the file TMP: with filePermissions
% (R2025a or later), else with Java, on Unix; owner, group, special bits,
% ACLs, and Windows attributes are not copied
m = mode_(f);
if ~isempty(m)
    chmod_(tmp, m);
elseif jvm && isunix
    java.nio.file.Files.setPosixFilePermissions( ...
        java.io.File(tmp).toPath(), ...
        java.nio.file.Files.getPosixFilePermissions( ...
            java.io.File(f).toPath(), ...
            javaArray('java.nio.file.LinkOption', 0)));
end
end

function m = mode_(f)
% the permission bits of the file F as text, e.g., rw-r--r-- ('' without
% filePermissions, R2025a or later, or on Windows)
m = '';
if exist('filePermissions', 'file')
    p = filePermissions(f);
    if isa(p, 'matlab.io.UnixPermissions')
        m = 'rwxrwxrwx';
        m(~cellfun(@(k) p.(k), bits_())) = '-';
    end
end
end

function chmod_(f, m)
% the permission bits of the file F set to the text M, e.g., rw-------
p = filePermissions(f);
k = bits_();
for i = 1:9
    if p.(k{i}) ~= (m(i) ~= '-')
        % one at a time: several names with mixed values in one call
        % left bits unchanged in R2025b
        setPermissions(p, k{i}, m(i) ~= '-');
    end
end
end

function k = bits_()
% the names of the permission bits of filePermissions, in the order rwx
% for the user, the group, and others
k = {'Readable', 'Writable', 'UserExecute', 'GroupRead', 'GroupWrite', ...
     'GroupExecute', 'OtherRead', 'OtherWrite', 'OtherExecute'};
end

function move_(tmp, t, jvm)
% rename TMP over T: with Java atomically, by rename(2) through
% File.renameTo on Unix (java.nio would write the name in NFD on macOS),
% and by Files.move with ATOMIC_MOVE on Windows; without Java by
% movefile, which is not atomic (T can be missing for a moment)
if jvm && isunix
    if ~java.io.File(tmp).renameTo(java.io.File(t))
        error('convertu:error', 'the file could not be renamed');
    end
elseif jvm
    o = javaArray('java.nio.file.CopyOption', 1);
    o(1) = java.nio.file.StandardCopyOption.ATOMIC_MOVE;
    java.nio.file.Files.move(java.io.File(tmp).toPath(), ...
                             java.io.File(t).toPath(), o);
else
    [ok, msg] = movefile(tmp, t, 'f');
    if ~ok
        error('convertu:error', '%s', msg);
    end
end
end

function hook_(tmp, stage)
% for the tests (MCONVERTU_TEST_FAIL): note the permission bits and the
% path of the temporary file TMP in MCONVERTU_TEST_TMP (e.g., rw-------
% /a/.b.json.tp123.tmp; not for a direct write), then fail
if ~isempty(tmp)
    setenv('MCONVERTU_TEST_TMP', [mode_(tmp) ' ' tmp]);
end
error('convertu:error', 'injected failure (%s)', stage);
end

function m = reason_(err)
% the reason of an error: its message, or for a Java exception of a file
% operation the reason the system gives (e.g., No such file or directory)
m = err.message;
if ~isa(err, 'matlab.exception.JavaException')
    return
end
x = err.ExceptionObject;
c = {'NoSuchFileException', 'No such file or directory'; ...
     'AccessDeniedException', 'Permission denied'; ...
     'FileAlreadyExistsException', 'File exists'; ...
     'NotDirectoryException', 'Not a directory'; ...
     'DirectoryNotEmptyException', 'Directory not empty'};
if isa(x, 'java.nio.file.FileSystemException')
    m = char(x.getReason());
    for i = 1:size(c, 1)
        if isempty(m) && isa(x, ['java.nio.file.' c{i, 1}])
            m = c{i, 2};
        end
    end
else
    m = char(x.getMessage());
end
if isempty(m)
    m = char(x.toString());
end
end

function tf = abs_(f)
% true if the path F is absolute
if ispc
    tf = ~isempty(regexp(f, '^([A-Za-z]:)?[\\/]', 'once'));
else
    tf = startsWith(f, '/');
end
end

function s = dump_(recs)
% records as a column struct array with the union of their keys
f = {};
k = cell(size(recs));
for j = 1:numel(recs)
    k{j} = matlab.lang.makeUniqueStrings( ...
               matlab.lang.makeValidName(recs{j}.k));
    f = [f, k{j}(~ismember(k{j}, f))];                         %#ok<AGROW>
end
c = cell(numel(f), numel(recs));
for j = 1:numel(recs)
    [~, i] = ismember(k{j}, f);
    c(i, j) = cellfun(@to_public_, recs{j}.v, 'UniformOutput', false);
end
if isempty(f)
    s = repmat(struct(), numel(recs), 1);
else
    s = cell2struct(c, f, 1);
end
end

function tf = istext_(s)
% a char row vector (or '') or a string scalar that is not missing
tf = (ischar(s) && (isrow(s) || isempty(s))) || ...
     (isstring(s) && isscalar(s) && ~ismissing(s));
end

function tf = isnull_(s)
% a missing element of a cell array: [] or a missing value
tf = (isnumeric(s) && isempty(s)) || isa(s, 'missing') || ...
     (isstring(s) && isscalar(s) && ismissing(s));
end

function fail_(varargin)
error('convertu:error', varargin{:});
end
