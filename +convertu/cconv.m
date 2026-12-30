function out = cconv(varargin)
%CCONV Convert text into a target classification with a JSON mapping.
%   OUT = convertu.cconv('to', FIELD, 'text', TEXT) converts each string
%   of TEXT into the field FIELD of the first record of the classification
%   whose regular expression matches it: e.g., country names in English,
%   French, Spanish, Russian, Czech, Arabic, or Chinese and ISO 3166-1
%   codes into any of these names or codes. convertu.cconv('info', true)
%   and convertu.cconv('dump', true) return the metadata and sources or the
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
%   syntax works too, in MATLAB) and correspond by name to the arguments
%   of cconv() in the Python package pyconvertu, the R package rconvertu,
%   and the Julia package ConvertU.jl. After import convertu.*, the
%   function can be called as cconv(...) (in MATLAB; Octave has no
%   import). mconvertu also runs in GNU Octave (see GNU Octave below).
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
%       are translated for MATLAB's REGEXP (or for Octave's, which is
%       PCRE) once, when the classification is read (see Regular
%       Expressions in the README), and matched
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
%       folder); +convertu/classification.json by default (five ancillary
%       files are beside it). Read when 'data' is not supplied. The file
%       must be UTF-8 (a byte order mark is skipped) and must not contain
%       NaN or Infinity, which are not JSON; a key repeated in a record
%       keeps its last value. The file is read on every call; the parsed
%       classification is cached by path and reused until the file changes.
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
%       Format in the README). The bundled files are written back byte for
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
%   or renaming fails, an existing file is left unchanged (or no file is
%   created), and the temporary file is removed where possible (a failure
%   to remove it is not reported). A path in a folder under
%   /dev or /proc, e.g., /dev/stdout or /dev/null (also through a link),
%   and a named pipe, which cannot be replaced, are written directly.
%   Without Java (matlab -nojvm), the rename is not atomic, a link is
%   resolved by isSymbolicLink as a whole and refused if it cannot be, and
%   a named pipe is refused (see MATLAB-Specific Differences in the
%   README). The bundled files read with 'info' and 'dump' are written back
%   byte for byte.
%
%   In both MATLAB and GNU Octave, ^istanbul$ in a custom classification
%   matches I, i, U+0130, and U+0131 as the first letter. Use (?-i:...)
%   for an exact spelling, e.g., ^(?-i:İ)stanbul$ for the dotted capital.
%   The bundled country classification has no city rule.
%
%   GNU Octave:
%
%   The same functions run in GNU Octave 11 (tested with 11.3). Both
%   MATLAB and Octave now convert ſlovakia (with a long s) to SVK. See
%   GNU Octave in the README for the comparison with version 1.1.0.
%   Octave text is
%   UTF-8, so mconvertu reads it as code points there: '.' and quantifiers
%   take a character above U+FFFF as one character, as in Python. Octave
%   has no string arrays and no missing text values (TEXT is a char row
%   vector or a cell array of char), no name=value syntax, and no import;
%   a char row vector that is not valid UTF-8 matches nothing and is
%   returned unchanged. Patterns are translated into PCRE2, and the
%   patterns that Python rejects and that Regular Expressions in the
%   README lists are rejected; others can still run, and a few match
%   differently, as listed under GNU Octave in the README (e.g., (?<=a|bc)
%   compiles, and case folding stays Unicode under the ASCII flag).
%   Matching is slower than in MATLAB (about 1.4 ms per text and field).
%   Writing uses system calls instead of Java: mkstemp and link(2) create
%   the temporary file, chmod(1) sets its permission bits, mv(1) renames
%   it atomically (rename(2)), and lstat, readlink, stat, and realpath(3)
%   follow links and tell a named pipe apart. As Octave does not look up
%   the private functions of a namespace, each call puts the
%   +convertu/private of its own copy at the front of the path and
%   restores the path at the end, also after an error; with that folder
%   itself as the current folder, the path is left as it is. A call also
%   works from a current folder that holds files named like its helpers
%   (e.g., the +convertu/private of another copy): it then runs from its
%   own private folder and returns to the caller's folder at the end.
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
persistent OCT
if isempty(OCT)
    OCT = exist('OCTAVE_VERSION', 'builtin') == 5;
end
here = '';                       % the caller's folder if the call moves
if OCT
    % Octave notes also a disabled warning in lastwarn (e.g., of text
    % compared with a number): the caller's is taken first and restored
    % at the end (and this file writes "catch err;", as Octave notes a
    % missing semicolon after "catch err" when it reads the file)
    [w0, id0] = lastwarn();
    % Octave does not look up the private functions of a namespace: the
    % +convertu/private of this copy goes to the front of the path for
    % this call only, and the path is restored at the end
    d = [fileparts(mfilename('fullpath')) filesep 'private'];
    here = pwd();
    if numel(here) > 7 && strcmp(here(end - 7:end), [filesep 'private']) ...
            && ~strcmp(here, d) && strcmp(canonicalize_file_name(here), ...
                                          canonicalize_file_name(d))
        d = here;                       % the same folder by another name
    end
    p0 = path();
    if strcmp(here, d)
        p0 = '';                % d is the current folder, searched first
    elseif strncmp(p0, [d pathsep], numel(d) + 1) || strcmp(p0, d)
        p0 = '';                                  % already first: kept
    elseif ~any(strcmp(strsplit(p0, pathsep), d))
        p0 = d;                         % not on the path: removed again
    end
    if ~isempty(p0)
        addpath(d);
    end
    % Octave looks in the current folder before the path: if it holds a
    % file named like a helper of this copy (e.g., in the +convertu/private
    % of another copy), the call runs from d, and a relative json_file is
    % still read or written from the caller's folder, which is restored
    % at the end
    if strcmp(here, d) || ~shadow_(here, d)
        here = '';
    end
    back = onCleanup(@() leave_(p0, d, w0, id0, here));
    if ~isempty(here)
        cd(d);
    end
end
o = opts_(varargin);
if o.has.data
    convertu.check_classification(o.data);
    if o.has.json_file
        % the complete text first: a value that cannot be written leaves
        % an existing file unchanged
        f = path_(o.json_file);
        try
            bytes = utf8_(json_write_(to_internal_(o.data)));
        catch err;                                      %#ok<NOSEMI>
            fail_('Unable to write to %s: %s', f, err.message);
        end
        save_(f, bytes, here);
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
    cls = load_(f, here);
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

% match NFC without outer whitespace, as Python, R, Julia, and Stata do; in
% Octave, text that is not valid UTF-8 matches nothing (as a missing value)
skip = miss;
if OCT
    skip = skip | ~cellfun(@utf8ok_, items);
end
if any(skip(:))
    t = items;
    t(~skip) = cellfun(@(s) trim_(nfc_(s)), items(~skip), ...
                       'UniformOutput', false);
else
    t = cellfun(@(s) trim_(nfc_(s)), items, 'UniformOutput', false);
end
val = cell(size(items));
hit = false(size(items));
hit(skip) = true;                                  % a missing value stays
% Native regexp counts the two UTF-16 units of a supplementary character
% separately. Use the scalar translation for those rows only.
wide = false(size(items));
if ~OCT && usejava('jvm')
    wide(~skip) = cellfun(@(s) any(s >= 55296 & s <= 56319), t(~skip));
end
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
    % A backreference compares the captured spelling using the flags
    % at the reference. Recode a copy only, leaving t for later rules.
    x = t(left);
    a = cls.alphabet{j};
    m = false(size(x));
    native = true(size(x));
    if ~isempty(a) || any(wide(left))
        take = 1:numel(x);
        if isempty(a)
            take = reshape(find(wide(left)), 1, []);
        end
        for k = take
            cp = cps_(x{k});
            table = a;
            rx = cls.rx{j};
            extra = [];
            if ~OCT && any(cp > 127)
                % Java's CIBackRef counts UTF-16 units but advances by
                % code point. Also supply case pairs missing from Java 11.
                extra = compact_(cp);
            end
            if ~isempty(extra)
                src = r.v(strcmp(r.k, 'regex'));
                try
                    [q, table] = py2mat_(src{1}, true, extra);
                    rx = java.util.regex.Pattern.compile(['(?dUiu)' q]);
                catch err
                    if ~isempty(a)
                        rethrow(err);
                    end
                    continue                      % native-only construct
                end
            elseif isempty(a)
                continue                          % unpaired surrogate
            end
            [found, pos] = ismember(cp, table(1, :));
            cp(found) = table(2, pos(found));
            x{k} = chr_(cp);
            if ~OCT
                matcher = rx.matcher(java.lang.String(x{k}));
                m(k) = matcher.find();
                native(k) = false;
            end
        end
    end
    % an empty match, e.g., of (?=a), counts, as in Python
    if any(native(:))
        y = regexp(x(native), cls.rx{j}, 'start', 'once', 'ignorecase', ...
                   'dotexceptnewline', 'emptymatch');
        m(native) = ~cellfun('isempty', y);
    end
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

function a = compact_(cp)
% MATLAB with Java only. Choose unused BMP spellings per subject. Retain
% word boundaries, distinct case and the case pairs of the original text.
% Java 11 uses Unicode 10. Supply the additional one-to-one case pairs
% through Unicode 15 (Georgian, Glagolitic, Latin, Vithkuqi and Medefaidrin).
persistent partner
if isempty(partner)
    georgian = [7312:7354 7357:7359];
    latin = [42936:2:42946 42951 42953 42960 42966 42968 42997];
    vithkuqi = [66928:66938 66940:66954 66956:66962 66964:66965];
    upper = [georgian 11311 latin 42948:42950 vithkuqi 93760:93791];
    small = [georgian-3008 11359 latin+1 42900 642 7566 ...
             vithkuqi+39 93792:93823];
    partner = zeros(1, max(small) + 1);
    partner(upper + 1) = small;
    partner(small + 1) = upper;
end
extra = cp > 65535;
known = cp < numel(partner);
extra(known) = extra(known) | partner(cp(known) + 1) ~= 0;
keys = unique(cp(extra));
if isempty(keys)
    a = [];
    return
end
lower = zeros(size(keys));
word = false(size(keys));
peer = zeros(size(keys));
for j = 1:numel(keys)
    if keys(j) < numel(partner)
        peer(j) = partner(keys(j) + 1);
    end
    if peer(j)
        % Only equality of the two keys matters here, not their order.
        lower(j) = min(keys(j), peer(j));
        word(j) = true;
        continue
    end
    c = int32(keys(j));
    lower(j) = double(java.lang.Character.toLowerCase(c));
    kind = java.lang.Character.getType(c);
    word(j) = any(kind == [1:5 9:11]);           % letters and numbers
end
% Prefer private-use characters for nonwords. A subject can use the
% entire block. Braille, box drawing and other caseless symbols are also
% nonwords. Exclude every original character before assigning any code.
pool = {[57344:63743 10240:10495 9472:10175 8592:8959], 19968:40908};
next = [1 1];
taken = false(1, 65536);
taken(cp(cp <= 65535) + 1) = true;
a = [keys; zeros(size(keys)); peer];
u = 192;
for j = 1:numel(keys)
    if a(2, j)
        continue
    end
    pair = find(lower == lower(j));
    if numel(pair) == 2
        % Use a non-ASCII pair so (?a:...) compares the spellings exactly.
        while true
            u = u + 1;
            if u > 65535
                fail_('too many distinct case pairs for a backreference');
            end
            v = double(java.lang.Character.toLowerCase(int32(u)));
            if v ~= u && v > 127 && ~any(taken([u v] + 1)) && ...
                    java.lang.Character.toUpperCase(int32(v)) == u
                break
            end
        end
        a(2, pair) = [u v];
        taken([u v] + 1) = true;
    else
        k = 1 + word(j);
        while next(k) <= numel(pool{k}) && taken(pool{k}(next(k)) + 1)
            next(k) = next(k) + 1;
        end
        if next(k) > numel(pool{k})
            fail_('too many distinct characters for a backreference');
        end
        a(2, j) = pool{k}(next(k));
        next(k) = next(k) + 1;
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

function cls = load_(f, base)
% read, parse, and split a classification file; the file is read on every
% call, and the parse is cached by path and reused while the bytes of the
% file are the same; a relative F is read from the folder BASE if it is
% not '' (Octave, when the call has left the caller's folder BASE)
persistent CACHE
if isempty(CACHE)
    CACHE = containers.Map();
end
g = f;
if ~isempty(base) && ~abs_(f)
    g = [base filesep f];
end
d = dir(g);
if ~isfile(g) || numel(d) ~= 1
    fail_('Classification file not found: %s', f);
end
key = fullfile(d.folder, d.name);
[fid, msg] = fopen(g, 'r');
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
if is_octave_()
    % Octave text is UTF-8: the bytes themselves, checked strictly
    if ~utf8ok_(bytes)
        fail_('Invalid JSON in %s: not valid UTF-8', f);
    end
    txt = char(bytes);
    if numel(bytes) >= 3 && isequal(bytes(1:3), uint8([239 187 191]))
        txt = txt(4:end);                          % byte order mark
    end
else
    % strict UTF-8: native2unicode replaces an invalid sequence with
    % U+FFFD, which does not encode back to the same bytes
    txt = native2unicode(bytes, 'UTF-8');
    b = unicode2native(txt, 'UTF-8');
    if numel(b) ~= numel(bytes) || any(b(:) ~= bytes(:))
        fail_('Invalid JSON in %s: not valid UTF-8', f);
    end
    if ~isempty(txt) && txt(1) == char(65279)      % byte order mark
        txt = txt(2:end);
    end
end
try
    a = json_read_(txt);
catch err;                                      %#ok<NOSEMI>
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
% unicode2native would write as U+FFFD, is an error; in Octave, whose text
% is UTF-8 already, so is text that is not valid UTF-8 (a lone surrogate
% is there the three bytes that the JSON reader gives a lone \uD800)
if is_octave_()
    u = double(s);
    if ~utf8ok_(u)
        k = find(u(1:end - 2) == 237 & u(2:end - 1) > 159 & ...
                 u(2:end - 1) < 192 & u(3:end) > 127 & u(3:end) < 192, 1);
        if isempty(k)
            error('convertu:error', 'text is not valid UTF-8');
        end
        error('convertu:error', ...
              'unpaired surrogate U+%04X cannot be encoded as UTF-8', ...
              53248 + (u(k + 1) - 128) * 64 + u(k + 2) - 128);
    end
    b = uint8(u);
    return
end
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

function save_(f, bytes, base)
% write BYTES to the file F (a relative F from the folder BASE, or from the
% current folder if BASE is '') so that a failure leaves F unchanged: a
% symbolic link is followed (target_), and the bytes go to a new temporary
% file in the folder of the file it reaches (by the real path of that
% folder), created exclusively (temp_), and owner-only before the first
% byte if it replaces a file (private_); the file is written, closed,
% given the permission bits of an existing file, and renamed over it,
% atomically with Java and in Octave (move_). An existing file that cannot
% be written to is refused before. After any failure, the temporary file
% is removed where possible (errors of the cleanup are not reported).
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
    if isempty(base)
        base = pwd;
    end
    a = [base filesep a];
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
            elseif is_octave_()
                chmod_(tmp, fresh_());             % mkstemp: owner-only
            end
            [fid, msg] = fopen(tmp, 'w');          % created by temp_
        else
            [fid, msg] = fopen(tmp, 'w');          % new, in a private folder
        end
    end
    if fid < 0
        error('convertu:error', '%s', msg);
    end
    if is_octave_()
        % Octave notes also a disabled warning in lastwarn (e.g., of its
        % own functions on their syntax): only those of writing count
        lastwarn('');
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
catch err;                                      %#ok<NOSEMI>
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
% directly. In Octave, a link is followed as with Java, with lstat and
% readlink
for hop = 1:41
    dev = devdir_(t, jvm);
    if dev || t(end) == '/' || t(end) == filesep
        return
    end
    if is_octave_()
        [s, err] = lstat(t);
        if err || ~S_ISLNK(s.mode)
            return
        end
        [u, err, msg] = readlink(t);
        if err
            fail_('Unable to write to %s: %s', f, msg);
        end
        if ~abs_(u)                                % joined as text
            u = [t(1:find(t == '/' | t == filesep, 1, 'last')) u];  %#ok<AGROW>
        end
    elseif jvm
        try
            p = java.io.File(t).toPath();
            if ~java.nio.file.Files.isSymbolicLink(p)
                return
            end
            q = java.nio.file.Files.readSymbolicLink(p);
        catch err;                                      %#ok<NOSEMI>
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
% Path.toRealPath; in Octave, from canonicalize_file_name (realpath(3));
% without Java, the current folder after cd(D)
r = '';
why = '';
if is_octave_()
    [r, err, why] = canonicalize_file_name(d);
    if err
        r = '';
    end
    return
end
if jvm
    try
        r = char(java.io.File(d).toPath().toRealPath( ...
                 javaArray('java.nio.file.LinkOption', 0)).toString());
    catch err;                                      %#ok<NOSEMI>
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
% also true for such a path, so it is told apart with Java (in Octave, with
% stat); without Java, a path that isfile takes but dir does not list as
% one file is refused
tf = false;
if is_octave_()
    [s, err] = stat(t);
    tf = ~err && ~S_ISREG(s.mode) && ~S_ISDIR(s.mode);
elseif jvm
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
% a new file; in Octave, mkstemp creates an owner-only file, and link(2)
% gives it the name, which fails if the name exists (on a file system
% without hard links, the file of mkstemp, .NAME.XXXXXX, is kept as it
% is); without Java, mkdir creates a private folder of that name, BOX
% (owner-only with filePermissions, R2025a or later), and the temporary
% file is NAME in it
box = '';
if is_octave_()
    h = name(cumsum(name < 128 | name > 191) <= 50);  % whole characters
else
    h = name(cumsum(~(name >= 56320 & name <= 57343)) <= 50);   % whole pairs
end
for k = 1:100
    [~, r] = fileparts(tempname);
    if k > 1
        r = sprintf('%s_%d', r, k);                % also if tempname repeats
    end
    tmp = fullfile(d, ['.' h '.' r '.tmp']);
    if is_octave_()
        [fid, m, msg] = mkstemp(fullfile(d, ['.' h '.XXXXXX']));
        if fid < 0
            error('convertu:error', '%s', msg);
        end
        fclose(fid);
        [err, msg] = link(m, tmp);                 % fails if TMP exists
        if ~err
            unlink(m);
            return
        elseif ~strcmp(msg, 'File exists')
            tmp = m;                               % no hard links
            return
        end
        unlink(m);
    elseif jvm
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
            catch err;                                      %#ok<NOSEMI>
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
% first byte is written (in Octave, mkstemp created it so)
if is_octave_()
    return
end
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
% filePermissions, R2025a or later, or on Windows; in Octave, from stat)
m = '';
if is_octave_()
    [s, err] = stat(f);
    if ~err && isunix
        m = 'rwxrwxrwx';
        m(~mod(floor(s.mode ./ 2 .^ (8:-1:0)), 2)) = '-';
    end
elseif exist('filePermissions', 'file')
    p = filePermissions(f);
    if isa(p, 'matlab.io.UnixPermissions')
        m = 'rwxrwxrwx';
        m(~cellfun(@(k) p.(k), bits_())) = '-';
    end
end
end

function chmod_(f, m)
% the permission bits of the file F set to the text M, e.g., rw------- (in
% Octave, which has no chmod function, with chmod(1))
if is_octave_()
    [s, out] = system(sprintf('chmod %o %s 2>&1', ...
                              (m ~= '-') * 2 .^ (8:-1:0)', sh_(f)));
    if s ~= 0
        error('convertu:error', '%s', strtrim(out));
    end
    return
end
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

function q = sh_(f)
% the path F quoted for sh(1) (Octave, for chmod and mv)
q = ['''' strrep(f, '''', '''\''''') ''''];
end

function m = fresh_()
% the permission bits of a new file as text, 0666 less the umask (Octave,
% whose umask gives the mask in octal digits, e.g., 22 for 0022)
u = umask(0);
umask(u);
u = mod(floor(u ./ [100, 10, 1]), 10) * [64; 8; 1];
m = 'rw-rw-rw-';
m(logical(mod(floor(u ./ 2 .^ (8:-1:0)), 2))) = '-';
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
% movefile, which is not atomic (T can be missing for a moment); in Octave
% atomically by rename(2) through mv(1) (Octave's rename and movefile
% remove T first, and movefile passes the names in double quotes)
if is_octave_()
    [s, out] = system(sprintf('mv -f %s %s 2>&1', sh_(tmp), sh_(t)));
    if s ~= 0
        error('convertu:error', '%s', strtrim(out));
    end
elseif jvm && isunix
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
    k{j} = fields_(recs{j}.k);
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

function leave_(p0, d, w0, id0, here)
% the end of a call in Octave, also after an error: the caller's folder
% HERE if the call has left it (not '', see shadow_; first, as rmpath
% cannot remove the current folder), the caller's path (rmpath is faster
% than path when d was not on it), and lastwarn
if ~isempty(here)
    try
        cd(here);
    catch
    end
end
if strcmp(p0, d)
    rmpath(d);
elseif ~isempty(p0)
    path(p0);
end
lastwarn(w0, id0);
end

function tf = shadow_(w, d)
% true if the folder W holds a file NAME.m, NAME.oct, or NAME.mex for a
% helper NAME.m in the folder D, which Octave would call instead of the
% helper (it looks in the current folder before the path); the names are
% read once, and the answer for W is kept while the modification time of
% W, which a file added, removed, or renamed changes, stays the same and
% is more than 2 seconds old
persistent C
if isempty(C) || ~strcmp(C.d, d)
    x = dir([d filesep '*.m']);
    n = regexprep({x.name}, '\.m$', '');
    C = struct('d', d, 'n', {sort([strcat(n, '.m'), strcat(n, '.oct'), ...
                                   strcat(n, '.mex')])}, ...
               'w', '', 't', NaN, 'tf', false);
end
[s, err] = stat(w);
if ~err && strcmp(C.w, w) && s.mtime == C.t
    tf = C.tf;
    return
end
tf = any(lookup(C.n, readdir(w), 'b'));
if ~err && time() - s.mtime > 2
    C.w = w;
    C.t = s.mtime;
    C.tf = tf;
end
end

function fail_(varargin)
error('convertu:error', varargin{:});
end
