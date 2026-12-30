# mconvertu — From/to Classification Converter for MATLAB

[![View mconvertu on File Exchange](https://www.mathworks.com/matlabcentral/images/matlab-file-exchange.svg)](https://www.mathworks.com/matlabcentral/fileexchange/185412-mconvertu)

![mconvertu: from text to codes and back](resources/mconvertu.png)

**mconvertu** converts text into a target classification with a JSON mapping of regular expressions: e.g., country names in English, French, Spanish, Russian, Czech, Arabic, or Chinese and ISO 3166-1 alpha-2, alpha-3, or numeric codes into any of these names or codes. It can also return the mapping and its metadata, validate a classification, and write a classification of your own to a JSON file. The functions are in the namespace `convertu`: `convertu.cconv`, its alias `convertu.convertu`, and `convertu.check_classification`.

Every input is matched in Unicode normalization form C (NFC) and without leading or trailing whitespace; the first record whose regular expression matches wins, and an input that matches nothing is returned unchanged (see [How Matching Works](#how-matching-works) and [Limitations](#limitations)). The regular expressions are Python `re` patterns, which mconvertu translates for MATLAB's `regexp`, or for GNU Octave's, which is PCRE (see [Regular Expressions](#regular-expressions)).

Version 1.2.0 of mconvertu corresponds to version 1.3.0 of the Python package [pyconvertu](https://github.com/econcz/pyconvertu), version 1.3.0 of the R package [rconvertu](https://github.com/econcz/rconvertu), version 1.1.0 of the Julia package `ConvertU.jl`, and Stata's [`pyconvertu`](https://github.com/econcz/stata-pyconvertu) 1.5.0 and [`cconv`](https://github.com/econcz/stata-cconv) 1.2.0: all six share the bundled classifications and give the same results on their codes and on their names in seven languages (see [Correspondence with Other Versions](#correspondence-with-other-versions)). mconvertu uses base MATLAB only (no toolboxes) and also runs in GNU Octave 11 ([GNU Octave](#gnu-octave)); the [MATLAB-specific differences](#matlab-specific-differences) are listed below. Changes between versions are listed in [CHANGELOG.md](CHANGELOG.md).

## Contents

- [Installation](#installation)
- [Quick Start](#quick-start)
- [How Matching Works](#how-matching-works): [In Plain Terms](#in-plain-terms), [The Bundled Classification](#the-bundled-classification), [The Classification Format](#the-classification-format)
- [Examples](#examples):
  [1. Names and Codes](#1-names-and-codes-to-iso-3166-1-codes),
  [2. Names in Seven Languages](#2-names-in-seven-languages),
  [3. Accents, Padding, and Unmatched Text](#3-accents-padding-and-unmatched-text),
  [4. Metadata and Records](#4-metadata-and-records-info-and-dump),
  [5. A Classification of Your Own](#5-a-classification-of-your-own-data),
  [6. Writing and Reading a File](#6-writing-and-reading-a-classification-file-json_file),
  [7. Validation](#7-validating-a-classification-convertucheck_classification)
- [User Reference](#user-reference): [`convertu.cconv`](#conversion-convertucconv-and-convertuconvertu), [`convertu.check_classification`](#validation-convertucheck_classification), [errors](#errors-convertuerror)
- [Warnings and Troubleshooting](#warnings-and-troubleshooting)
- [Limitations](#limitations)
- [Regular Expressions](#regular-expressions)
- [MATLAB-Specific Differences](#matlab-specific-differences)
- [GNU Octave](#gnu-octave)
- [Correspondence with Other Versions](#correspondence-with-other-versions)
- [What's New in 1.2.0](#whats-new-in-120)
- [Citing](#citing)
- [Acknowledgments](#acknowledgments) · [License](#license)

## Installation

For version 1.2.0, use the [release assets](https://github.com/econcz/mconvertu/releases/tag/v1.2.0). With conda, run `conda install -c ilyabolotov matlab-mconvertu=1.2.0` and add `fullfile(getenv('CONDA_PREFIX'), 'share', 'matlab', 'mconvertu')` to the MATLAB or GNU Octave path.

In MATLAB, install mconvertu from [File Exchange](https://www.mathworks.com/matlabcentral/fileexchange/185412-mconvertu) (Add-Ons › Get Add-Ons) or open `mconvertu.mltbx` from the [latest release](https://github.com/econcz/mconvertu/releases/latest).

Alternatively, download or clone [mconvertu](https://github.com/econcz/mconvertu), then add the folder containing `+convertu` to the MATLAB path:

```matlab
addpath('path/to/mconvertu')
```

mconvertu needs base MATLAB only (no toolboxes); version 1.2.0 is tested on MATLAB R2025b (earlier versions also on R2026b), and the examples below were run with R2025b. The functions are in the namespace (package) `convertu`: call them as `convertu.cconv(...)`, or `import convertu.*` and then `cconv(...)`. The namespace keeps `cconv` apart from the function of the same name in the Signal Processing Toolbox.

mconvertu also runs in GNU Octave 11 (tested with Octave 11.3): add the same folder with `addpath('path/to/mconvertu')` and call `convertu.cconv(...)`. It is one package for both: the same namespace, functions, and files, which detect the runtime once and differ only where Octave must (its text is UTF-8 bytes, its `regexp` is PCRE, and it has no Java here). For a packaged [GitHub release](https://github.com/econcz/mconvertu/releases), use `pkg install` with the downloaded Octave archive, then `pkg load mconvertu` in each session. Octave has no string arrays, no name=value syntax, and no `import`, so pass the text as a char row vector or a cell array of char and call the functions with the namespace; see [GNU Octave](#gnu-octave) for all differences.

## Quick Start

The example converts two country names into ISO 3166-1 alpha-3 codes and a padded name into the French short name.

```matlab
% a cell array gives a cell array, a char vector gives a char vector
disp(convertu.cconv('to', 'iso3', 'text', {'Czech Republic', 'Slovakia'}))
disp(convertu.cconv('to', 'name_fr', 'text', '  Afghanistan '))
```

Output:

```text
    {'CZE'}    {'SVK'}

Afghanistan (l')
```

`'to'` names the field to return, here the alpha-3 code (`iso3`) and the French short name (`name_fr`) of the bundled ISO 3166-1 classification. The padding of `'  Afghanistan '` is removed before matching; an input that matches no record would be returned unchanged. A string array gives a string array ([Example 1](#1-names-and-codes-to-iso-3166-1-codes)).

When reading the output, look first at:

- **unconverted inputs**, i.e., values that are not valid codes of the target field: they matched no record, or a record whose value in the target field is `null` ([Example 3](#3-accents-padding-and-unmatched-text)); for an exact audit, convert into a field that has a distinct, non-null value in every record, such as `iso3`;
- **empty values**: the field is empty in the matched record (the numeric code of Kosovo, [Example 1](#1-names-and-codes-to-iso-3166-1-codes)).

## How Matching Works

### In Plain Terms

`convertu.cconv` converts each input string in four steps:

1. **Clean copy.** The input is put into Unicode normalization form C (NFC) and stripped of leading and trailing whitespace: the characters Python's `str.strip()` removes (U+0009–U+000D, U+001C–U+0020, U+0085, U+00A0, U+1680, U+2000–U+200A, U+2028, U+2029, U+202F, U+205F, and U+3000). Decomposed accents (`e` followed by U+0301) and padding therefore give the same result as the composed, trimmed text. mconvertu computes NFC itself, without Java.
2. **Patterns.** Every record with a non-empty `regex` is translated for MATLAB's `regexp` (or Octave's) once, when the classification is read ([Regular Expressions](#regular-expressions)), and matched case-insensitively (`'ignorecase'`), with `.` not matching a newline (`'dotexceptnewline'`) and without a multiline flag, so `^` and `$` anchor the whole input. A pattern that the translation rejects (those that Python rejects, as far as [Regular Expressions](#regular-expressions) lists them) or that does not compile after the translation is skipped.
3. **First match wins.** The records that have the field `'to'` are tried in the order of the file; the value of that field in the first record whose pattern matches is returned (the input itself if that value is `null`). A match that consumes no characters counts, as in Python: e.g., the pattern `(?=a)` matches the input `a`.
4. **Unmatched input.** An input that matches nothing is returned unchanged, not normalized or trimmed.

Three properties matter most in practice:

- **The order of the records matters.** The first matching record wins, so a broad pattern placed early takes the inputs of the records after it. In the bundled classification, every code and every name in the seven languages matches exactly one record, also decomposed and padded.
- **Unmatched text passes through.** The output can mix converted values and unconverted inputs; compare it with the values of the field (e.g., from `'dump'`) to find the inputs that were not converted ([Example 3](#3-accents-padding-and-unmatched-text)).
- **The patterns are Python `re` patterns** in every version: mconvertu translates them for MATLAB's `regexp` (and for PCRE in Octave), R and Julia run them with PCRE2 (rconvertu always sets `perl = TRUE`; MATLAB, GNU Octave, and Julia have no such setting and need none), and Stata's `cconv` runs them with ICU. A classification meant for all versions should use the portable subset described in [The Classification Format](#the-classification-format).

### The Bundled Classification

`+convertu/classification.json` is the ISO 3166-1 list of countries and territories (250 records), the same file as the default classification of the Python, R, Julia, and Stata versions:

| Field | Content | Recognized as input |
|---|---|---|
| `iso2` | alpha-2 code, e.g., `"AF"` | yes |
| `iso3` | alpha-3 code, e.g., `"AFG"` | yes |
| `isoN` | numeric code, three digits as text, e.g., `"004"` (empty for Kosovo) | yes |
| `name_en` | English short name, e.g., `"Afghanistan"` | yes |
| `name_fr` | French short name, e.g., `"Afghanistan (l')"` | yes |
| `name_es` | Spanish short name, e.g., `"Afganistán"` | yes |
| `name_ru`, `name_cs` | Russian and Czech short names, e.g., `"Афганистан"` and `"Afghánistán"` | yes |
| `name_ar`, `name_zh` | Arabic and Chinese short names, e.g., `"أفغانستان"` and `"阿富汗"` | yes |

The regular expressions take the three codes and the names in all seven languages: English, French, Spanish, Russian, Czech, Arabic, and Chinese (with common variants such as *Ivory Coast*, *Burma*, or *Holland*). Every name field is thus recognized as input and available as output. The metadata describe the fields, and the four sources are listed by `'info'` ([Example 4](#4-metadata-and-records-info-and-dump)). Five ancillary classifications in the same format are in the same folder and are read with `'json_file'`: `iso0639-2_all.json` (ISO 639 languages, 487 records), `iso4217-2026_all.json` (ISO 4217 currencies, 182), `isogroups-un_m49.json` (regions of the United Nations M49 standard, 251), `isogroups-imf_weo.json` (country groups of the International Monetary Fund, 196), and `isogroups-eu_ea.json` (European Union and euro area, 28). Their codes and their names in the seven languages are recognized in the same way; `fullfile(fileparts(which('convertu.cconv')), 'iso4217-2026_all.json')` gives the path of one.

### The Classification Format

A classification is a JSON array of records, each with a `regex` and any other fields, followed by one `metadata` object (descriptions of the fields) and one `sources` array:

```json
[
  {
    "regex": "^(.*afgh.*|\\s*AFG\\s*|\\s*AF\\s*|\\s*004\\s*)$",
    "iso2": "AF",
    "iso3": "AFG",
    "isoN": "004",
    "name_en": "Afghanistan",
    "name_fr": "Afghanistan (l')"
  },
  {
    "metadata": {
      "iso3": "ISO 3166-1 alpha-3 code",
      "name_en": "English short name"
    }
  },
  {
    "sources": [
      "[https://www.iso.org/obp/ui/#search](ISO 3166-1)"
    ]
  }
]
```

- **Records.** Only `regex` has a meaning; the other fields are the classifications to convert into. A record without the field `'to'` is skipped for that conversion.
- **Metadata and sources.** Exactly one of each; `convertu.check_classification` checks the structure ([Example 7](#7-validating-a-classification-convertucheck_classification)), and `convertu.cconv` checks `'data'` with the same rules and messages.
- **Portable patterns.** For a file that works alike in all versions, write the characters themselves (a literal `é`, `č`, `я`, or `中`) rather than `\xe9`, `\u00e9`, or `\N{...}` escapes (PCRE has no `\u`), `[0-9]` rather than `\d`, and a written-out class such as `[^a-z0-9_À-ɏͰ-ӿḀ-ỿ]` rather than `\W` or `\b`, as in the bundled files; look-aheads such as `(?!...)` work in every version (in R through PCRE2, which rconvertu always uses), and the bundled patterns stay within 2,045 bytes. For older versions, use `[iIİı]` to match all four forms of `i`. Unicode versions can differ on newly assigned letters, and special case folds vary (ICU matches `ß` with `ss` and the ligature U+FB06 with `st`). For portable patterns, use numbered groups instead of `(?P<name>...)` and literal letters instead of Python's octal escapes.

In MATLAB, a classification is passed as `'data'` in either of two layouts, both accepted by `convertu.check_classification`:

- **A cell array** in the layout of the file: the records as structs, followed by a struct with the field `metadata` and a struct with the field `sources`, as `jsondecode()` reads a classification file ([Example 5](#5-a-classification-of-your-own-data)). `jsondecode()` makes field names valid, so a key such as `* (Footnotes)` is read as `x__Footnotes_`. Elements that are not objects (see below) are ignored and left out of a written file.
- **A scalar struct** with the fields `records` (a struct array or a cell array of structs), `metadata` (a struct, or an n-by-2 cell array {key, description}, as `'info'` returns it), and `sources` (a cell array of char, a string array, or one char row vector). It is used as its records followed by `{"metadata": ...}` and `{"sources": [...]}`, the layout of the file, which is what `'info'` and `'dump'` return and what `'json_file'` writes. A record therefore cannot have a field `metadata` or `sources`, which would make it a wrapper in the layout of the file (`` a record cannot have a `metadata` or `sources` key ``), and records that are not objects are ignored and left out of a written file.

An object (a JSON object) is a scalar struct or a `containers.Map` with char keys (`KeyType` `'char'`), which counts as a scalar struct everywhere: as the struct of the second layout, as an element of the first (with a key `metadata` or `sources`, it is that wrapper), as a record (its `regex` counts), as metadata, and as the value of a field. Its keys are written in sorted order, the order in which a `containers.Map` keeps them. A `containers.Map` with other keys (e.g., `KeyType` `'double'`) is not an object: as an element or a record, it is ignored and left out of a written file; as metadata, it is refused; and as the value of a field, it cannot be written (`a value of class containers.Map with KeyType double cannot be written as JSON`).

```matlab
data = struct( ...
    'records', struct('regex', '^(.*afgh.*|\s*AFG\s*|\s*AF\s*|\s*004\s*)$', ...
                      'iso3', 'AFG', 'name_en', 'Afghanistan'), ...
    'metadata', {{'iso3', 'ISO 3166-1 alpha-3 code'; ...
                  'name_en', 'English short name'}}, ...
    'sources', {{'[https://www.iso.org/obp/ui/#search](ISO 3166-1)'}});
disp(convertu.cconv('data', data, 'to', 'iso3', 'text', 'Afghanistan'))
```

Output:

```text
AFG
```

The output of `'info'` and `'dump'` builds such a struct, e.g., to add records to the bundled classification:

```matlab
info = convertu.cconv('info', true);
data = struct('records', convertu.cconv('dump', true), ...
              'metadata', {info.metadata}, 'sources', {info.sources});
```

`convertu.cconv('data', ..., 'json_file', ...)` writes the file as Python's `json.dump(..., ensure_ascii=False, indent=2)` writes it, escaping quotes and backslashes itself, so a regular expression needs no extra escaping ([Example 6](#6-writing-and-reading-a-classification-file-json_file)):

- a struct as its records, followed by `{"metadata": {...}}` and `{"sources": [...]}`;
- a cell array as its elements, in their order;
- without the elements of the cell array, and the records, that are not objects (numbers, text, `[]`, cell arrays, struct arrays, a `containers.Map` whose keys are not char), which are ignored everywhere else;
- `sources` always as an array, also in an element that holds both `metadata` and `sources`.

The complete text is built first: a value that cannot be written (e.g., a function handle, a complex number, text with an unpaired surrogate, or `NaN`, `Inf`, or `-Inf`, which are not JSON) throws `Unable to write to …: …` before anything is written (for `NaN` and `Inf`, `Unable to write to …: NaN and Infinity are not valid JSON`; for a complex number, also one that holds `NaN`, `Unable to write to …: complex numbers are not valid JSON`). The text is then written to a new temporary file in the same folder (`.<name>.<random>.tmp`, where `<name>` is the first 50 characters of the file's name, so that a name of up to 255 bytes can be written), which is closed and renamed over the destination, so a failed write leaves an existing file unchanged:

- the temporary file is created only if no file has its name (`java.io.File.createNewFile`): a file that happens to have that name is never opened, truncated, moved, or deleted, and another name is taken;
- when it replaces a file, the temporary file is made readable and writable by the user only before the text is written into it, and it gets the permission bits of the file (read, write, and execute for the user, the group, and others, copied with `filePermissions` of MATLAB R2025a or later, or with Java, on macOS and Linux) after it is closed; a new file gets the mode of any new file (`0666` less the umask). As the file is replaced by a new one, its owner, special bits, access control lists, and extended attributes are not kept, and its other hard links keep the old contents;
- the rename is atomic (`rename(2)` through `java.io.File.renameTo`; on Windows, `java.nio.file.Files.move` with `ATOMIC_MOVE`): a program that reads the file meanwhile finds the old or the new text, never a missing or partial file;
- a symbolic link is written through: it is followed one link at a time, up to 40 links (more give `Too many levels of symbolic links`), with its text as written (an absolute text replaces the path, and a relative one is joined to the folder of the link). Nothing is normalized, so a link that the system cannot follow, e.g., `absent/../victim` without a folder `absent` (`No such file or directory`) or `victim/` with `victim` a file (`Not a directory`), and a destination that ends in `/` are refused and change nothing. The file the link leads to, also one that does not exist yet, is replaced, and the link stays a link;
- a read-only file is refused (`Unable to write to …: Permission denied`), and so is a folder; the folder of the file must be writable, since the temporary file is created there;
- any error or warning in writing, flushing, closing, or renaming (e.g., a full disk) throws `Unable to write to …: <reason>`, removes the temporary file, and leaves an existing file unchanged (or creates no file); the caller's `lastwarn` is kept;
- a path whose folder has a real path under `/dev` or `/proc`, e.g., `/dev/stdout` (also when the standard output goes to a file), `/dev/fd/1`, or `/dev/null`, is written directly, also when a link leads to it, and a link in such a folder is not followed further; so is a named pipe anywhere (MATLAB's `isfile` is true for it, so it is told apart from a regular file with Java). Neither can be replaced: they are written without a temporary file, with the same checks of writing and closing. `/dev/../<folder>/<file>` is not in such a folder (`/dev/..` is `/`) and is written through a temporary file.

These steps use Java; under `matlab -nojvm`, the rename is not atomic, and some links and named pipes are refused ([MATLAB-Specific Differences](#matlab-specific-differences)). In GNU Octave, they use system calls with the same effect, and the rename is atomic ([GNU Octave](#gnu-octave)).

JSON numbers are doubles: integers beyond 2^53 may be rounded, a number with an integer value is written without a decimal point (`2.0` as `2`), and negative zero is written as `0`.

The bundled file read with `'info'` and `'dump'`, as above, is written back byte for byte. The struct array of `'dump'` is not a lossless copy of every classification, however: it gives every record every key, with `[]` (written and read as `null`) where a record lacked one, and it makes the keys valid field names (`dash-key` becomes `dash_key`). Reused as `'data'`, it can change the matching: a record that was skipped for a field it lacked now takes the inputs it matches and returns them unchanged. Below, the first record has no `out`, so `'a'` is converted by the second record into `B`; after a replay of `'dump'`, the first record has `out = []` (`null`) and returns the input.

```matlab
rows = {struct('regex', '^a$', 'x', 'A'); ...
        struct('regex', '^a$', 'x', 'B', 'out', 'B'); ...
        struct('metadata', struct('x', 'value')); ...
        struct('sources', {{'internal'}})};
disp(convertu.cconv('data', rows, 'to', 'out', 'text', 'a'))

% a replay of 'info' and 'dump'
info = convertu.cconv('data', rows, 'info', true);
replay = struct('records', convertu.cconv('data', rows, 'dump', true), ...
                'metadata', {info.metadata}, 'sources', {info.sources});
disp(convertu.cconv('data', replay, 'to', 'out', 'text', 'a'))
```

Output:

```text
B
a
```

To keep a classification exactly, keep its file and read it with `'json_file'`, or pass `'data'` as a cell array of records that have their own fields only, as `rows` above; written with `'json_file'`, such a cell array keeps its records as they are.

## Examples

Each example is self-contained. The output shown was produced by running it with mconvertu 1.1.0 (MATLAB R2025b, macOS arm64), except for the `İstanbul` example (version 1.1.2) and the output of Examples 2 and 4 (version 1.2.0). The results are displayed with `disp`; Examples 1 and 2 show several fields side by side in a `table`. The original examples, with the same results, are in the READMEs of pyconvertu, rconvertu, and ConvertU.jl and, as Stata commands, in the help files of `pyconvertu` and `cconv`; the command-line example of pyconvertu has no MATLAB counterpart.

### 1. Names and Codes to ISO 3166-1 Codes

Names in English or French and codes of any kind are converted into two of the codes and back into the English name.

```matlab
% input: names in English and French, an alpha-2 and a numeric code
text = ["Czechia"; "Slovaquie"; "DE"; "004"; "Kosovo"; "Atlantis"];

% results
iso3    = convertu.cconv('to', 'iso3',    'text', text);
isoN    = convertu.cconv('to', 'isoN',    'text', text);
name_en = convertu.cconv('to', 'name_en', 'text', text);
disp(table(text, iso3, isoN, name_en))
```

Output:

```text
       text           iso3          isoN          name_en
    ___________    __________    __________    _____________

    "Czechia"      "CZE"         "203"         "Czechia"
    "Slovaquie"    "SVK"         "703"         "Slovakia"
    "DE"           "DEU"         "276"         "Germany"
    "004"          "AFG"         "004"         "Afghanistan"
    "Kosovo"       "XKX"         ""            "Kosovo*"
    "Atlantis"     "Atlantis"    "Atlantis"    "Atlantis"
```

The numeric codes are text with three digits (`"004"`, not `4`). Kosovo has no ISO 3166-1 numeric code, so its `isoN` is empty, and its English name carries the footnote mark of the metadata (`* (Footnotes)`). *Atlantis* matches no record and is returned unchanged. A string array gives a string array of the same size.

### 2. Names in Seven Languages

The names in English, French, Spanish, Russian, Czech, Arabic, and Chinese are output fields, and the regular expressions recognize all of them as input, so a name in one language converts into any other language or into a code.

```matlab
% input: names in English and French
text = ["Germany"; "Chine"; "United States of America"];

% results
name_cs = convertu.cconv('to', 'name_cs', 'text', text);
name_ru = convertu.cconv('to', 'name_ru', 'text', text);
name_zh = convertu.cconv('to', 'name_zh', 'text', text);
disp(table(text, name_cs, name_ru, name_zh))

% Spanish, Russian, Czech, Chinese, and Arabic names as input
text = ["Alemania"; "Китай"; "Japonsko"; "法国"; "مصر"];
iso3 = convertu.cconv('to', 'iso3', 'text', text);
disp(table(text, iso3))
```

Output:

```text
               text                       name_cs                       name_ru                    name_zh
    __________________________    ________________________    ___________________________    ___________________

    "Germany"                     "Německo"                   "Германия"                     "德国"
    "Chine"                       "Čína"                      "Китай"                        "中华人民共和国"
    "United States of America"    "Spojené státy americké"    "Соединённые Штаты Америки"    "美利坚合众国（美国）"

       text       iso3
    __________    _____

    "Alemania"    "DEU"
    "Китай"       "CHN"
    "Japonsko"    "JPN"
    "法国"        "FRA"
    "مصر"         "EGY"
```

*Alemania*, *Китай*, *Japonsko*, *法国*, and *مصر* are Germany, China, Japan, France, and Egypt in Spanish, Russian, Czech, Chinese, and Arabic. A name in another language, e.g., *Deutschland*, is returned unchanged.

### 3. Accents, Padding, and Unmatched Text

The input is matched in NFC without outer whitespace; an input that matches nothing comes back exactly as it was.

```matlab
% input: a decomposed accent with padding (e + U+0301, a tab), composed and
% unaccented spellings, upper case, an unknown name, and an empty string
text = ["  Re" + char(769) + "union" + char(9), "Côte d'Ivoire", ...
        "Cote d'Ivoire", "CÔTE D'IVOIRE", "Atlantis", ""];

% results
disp(convertu.cconv('to', 'iso3', 'text', text))
disp(convertu.cconv('to', 'iso3', 'text', {' Atlantis '}))
```

Output:

```text
    "REU"    "CIV"    "CIV"    "CIV"    "Atlantis"    ""

    {' Atlantis '}
```

The unmatched `' Atlantis '` keeps its padding: only the copy that is matched is cleaned. The second call passes a cell array, whose display shows the padding inside the quotes.

### 4. Metadata and Records: `'info'` and `'dump'`

`'info'` returns the metadata and sources, `'dump'` the records; neither converts anything.

```matlab
% metadata and sources
info = convertu.cconv('info', true);
disp(strjoin(info.metadata(:, 1)', ', '))       % the described fields
disp(numel(info.sources))                        % the number of sources

% records
records = convertu.cconv('dump', true);
disp(numel(records))
afg = records(strcmp({records.iso3}, 'AFG'));
disp(rmfield(afg, 'regex'))
```

Output:

```text
* (Footnotes), iso2, iso3, isoN, name_ar, name_cs, name_en, name_es, name_fr, name_ru, name_zh
     4

   250

       iso2: 'AF'
       iso3: 'AFG'
       isoN: '004'
    name_en: 'Afghanistan'
    name_fr: 'Afghanistan (l')'
    name_es: 'Afganistán'
    name_ru: 'Афганистан'
    name_cs: 'Afghánistán'
    name_ar: 'أفغانستان'
    name_zh: '阿富汗'
```

`'info'` returns a struct: `metadata` is an n-by-2 cell array {key, description} with the keys as in the file, and `sources` is a cell array of char. `'dump'` returns a column struct array with one field per key.

### 5. A Classification of Your Own: `'data'`

A classification can be supplied directly, here a cell array of two records with a field `region`, the metadata, and the sources.

```matlab
% classification
regions = { ...
    struct('regex', '^(.*czech.*|\s*CZE?\s*)$', 'iso3', 'CZE', ...
           'region', 'Europe'), ...
    struct('regex', '^(.*afgh.*|\s*AFG?\s*)$', 'iso3', 'AFG', ...
           'region', 'Asia'), ...
    struct('metadata', struct('iso3', 'ISO 3166-1 alpha-3 code', ...
                              'region', 'Continent')), ...
    struct('sources', ...
           {{'[https://unstats.un.org/unsd/methodology/m49/](UN M49)'}})};

% results
disp(convertu.cconv('data', regions, 'to', 'region', ...
                    'text', ["Czechia" "AF" "Atlantis"]))
disp(convertu.cconv('data', regions, 'to', 'iso3', ...
                    'text', ["Czech Republic" " cz "]))
```

Output:

```text
    "Europe"    "Asia"    "Atlantis"

    "CZE"    "CZE"
```

A MATLAB char vector needs no escaping of the backslash: `'\s'` is the two characters of the pattern, which a JSON file stores as `"\\s"`.

The country classification has no city rule. In a custom classification, `^istanbul$` matches all four initials. To distinguish `İstanbul` from `Istanbul`, put the rule that requires a dotted capital first. The same code works in GNU Octave.

```matlab
cities = { ...
    struct('regex', '^(?-i:İ)stanbul$', 'label', 'dotted'), ...
    struct('regex', '^istanbul$', 'label', 'other'), ...
    struct('metadata', struct('label', 'Initial')), ...
    struct('sources', {{'Example'}})};
text = {'İstanbul', 'Istanbul', 'istanbul', 'ıstanbul'};
labels = convertu.cconv('data', cities, 'to', 'label', 'text', text);
disp(strjoin(labels, ', '))
```

Output:

```text
dotted, other, other, other
```

NFC turns `I` followed by a combining dot (U+0307) into `İ`, but `i` followed by the same dot remains two characters. Neither rule consumes the extra dot.

### 6. Writing and Reading a Classification File: `'json_file'`

With both `'data'` and `'json_file'`, the classification is written to the file and the file name is returned; with `'json_file'` alone, the file is read.

```matlab
regions = { ...
    struct('regex', '^(.*czech.*|\s*CZE?\s*)$', 'iso3', 'CZE', ...
           'region', 'Europe'), ...
    struct('regex', '^(.*afgh.*|\s*AFG?\s*)$', 'iso3', 'AFG', ...
           'region', 'Asia'), ...
    struct('metadata', struct('iso3', 'ISO 3166-1 alpha-3 code', ...
                              'region', 'Continent')), ...
    struct('sources', ...
           {{'[https://unstats.un.org/unsd/methodology/m49/](UN M49)'}})};

% write
f = fullfile(tempname, 'regions.json');
mkdir(fileparts(f));
convertu.cconv('data', regions, 'json_file', f);

% read
disp(convertu.cconv('json_file', f, 'to', 'region', ...
                    'text', ["CZE" "Afghanistan"]))
fid = fopen(f);
disp(native2unicode(fread(fid, Inf, '*uint8')', 'UTF-8'))
fclose(fid);
```

Output:

```text
    "Europe"    "Asia"

[
  {
    "regex": "^(.*czech.*|\\s*CZE?\\s*)$",
    "iso3": "CZE",
    "region": "Europe"
  },
  {
    "regex": "^(.*afgh.*|\\s*AFG?\\s*)$",
    "iso3": "AFG",
    "region": "Asia"
  },
  {
    "metadata": {
      "iso3": "ISO 3166-1 alpha-3 code",
      "region": "Continent"
    }
  },
  {
    "sources": [
      "[https://unstats.un.org/unsd/methodology/m49/](UN M49)"
    ]
  }
]
```

pyconvertu, rconvertu, and ConvertU.jl write the same bytes, and Stata's `pyconvertu __dump` writes the same layout from data in memory; the file can be read by every version.

### 7. Validating a Classification: `convertu.check_classification`

`convertu.check_classification` accepts either the cell array layout of a classification file or a struct with the fields `records`, `metadata`, and `sources`, as `convertu.cconv` does for `'data'`; it throws an error with the identifier `convertu:error` for an invalid one.

```matlab
regions = { ...
    struct('regex', '^(.*czech.*|\s*CZE?\s*)$', 'iso3', 'CZE', ...
           'region', 'Europe'), ...
    struct('regex', '^(.*afgh.*|\s*AFG?\s*)$', 'iso3', 'AFG', ...
           'region', 'Asia'), ...
    struct('metadata', struct('iso3', 'ISO 3166-1 alpha-3 code', ...
                              'region', 'Continent')), ...
    struct('sources', ...
           {{'[https://unstats.un.org/unsd/methodology/m49/](UN M49)'}})};

% the cell array layout and the struct layout
disp(convertu.check_classification(regions))
disp(convertu.check_classification(struct( ...
    'records',  {regions(1:2)}, ...
    'metadata', regions{3}.metadata, ...
    'sources',  {regions{4}.sources})))

% an invalid classification: no metadata
try
    convertu.check_classification(regions([1 2 4]));
catch err
    disp(err.identifier)
    disp(err.message)
end
```

Output:

```text
   1

   1

convertu:error
exactly one `metadata`
```

`disp(true)` displays `1`.

## User Reference

The help texts describe every function and option (`help convertu.cconv`, `help convertu.check_classification`, and `help convertu.convertu`, which begins with an overview of mconvertu; `help convertu` lists the functions); this section summarizes them.

### Conversion: `convertu.cconv` and `convertu.convertu`

```matlab
out  = convertu.cconv('to', FIELD, 'text', TEXT)
out  = convertu.cconv('json_file', FILE, 'to', FIELD, 'text', TEXT)
out  = convertu.cconv('data', DATA, 'to', FIELD, 'text', TEXT)
info = convertu.cconv('info', true)
recs = convertu.cconv('dump', true)
file = convertu.cconv('data', DATA, 'json_file', FILE)
```

Convert text into a target classification, or return the metadata or the records of the classification. The options are name-value pairs (names in any case; `name=value` syntax works too in MATLAB, not in Octave) and correspond by name to the arguments of `cconv()` in pyconvertu, rconvertu, and ConvertU.jl. `convertu.convertu` is an alias of `convertu.cconv`, as `convertu` is of `cconv` in pyconvertu, rconvertu, and ConvertU.jl.

**Options:**

`'data'` : *struct* or *cell array*, default = `[]`<br>
A classification supplied directly, in either layout accepted by `convertu.check_classification`, and checked by it, with its messages ([The Classification Format](#the-classification-format)): a cell array in the layout of a file, or a scalar struct with the fields `records`, `metadata`, and `sources`, which is used as its records followed by `{"metadata": ...}` and `{"sources": [...]}`, so a record cannot have a field `metadata` or `sources`. A `containers.Map` with char keys counts as a scalar struct everywhere; elements of the cell array, and records, that are not objects (scalar structs or such Maps) are ignored and left out of a written file. Without `'json_file'`, it is used for the conversion; with `'json_file'`, it is written to that file in the layout of a file, and the file name is returned. Only `[]` counts as not given: any other value, also an empty one such as `{}`, is checked.

`'json_file'` : *char* or *string*, default = the bundled `+convertu/classification.json`<br>
Path of a classification JSON file (a leading `~` is the home folder). Read when `'data'` is not supplied. The file must be UTF-8 (a byte order mark is skipped) and must not contain `NaN` or `Infinity`, which are not JSON; a key repeated in a record keeps its last value. The file is read on every call; the parsed classification is cached by path and reused until the file's contents change. Five ancillary classifications are in the same folder (see [The Bundled Classification](#the-bundled-classification)).

`'info'` : *logical*, default = `false`<br>
Return a struct with the fields `metadata`, an n-by-2 cell array {key, description} with the keys exactly as in the file (e.g., `'* (Footnotes)'`), and `sources`, a cell array of char. No conversion. `true`, `false`, `1`, and `0` are accepted.

`'dump'` : *logical*, default = `false`<br>
Return the records (without the `metadata` and `sources` entries) as a column struct array: one field per key, made a valid field name with `matlab.lang.makeValidName`, and `[]` where a record lacks the key. No conversion. `true`, `false`, `1`, and `0` are accepted. The struct array is not a lossless copy: reused as `'data'`, it can change the matching of records that lack a field ([The Classification Format](#the-classification-format)).

`'to'` : *char* or *string*<br>
The field to return from the matched record, e.g., `'iso3'`: a non-empty char row vector or string scalar, required unless `'info'` or `'dump'` is set or `'data'` is written to `'json_file'`. Records without this field are skipped; if no record has it, the text is returned unchanged.

`'text'` : *char*, *string array*, or *cell array of char*, default = `{}`<br>
The text to convert, with the result in the same form: a char row vector gives the value of the field (or the input if nothing matches), a cell array gives a cell array of the same size, and a string array gives a string array of the same size, with a number as a string; `[]` gives `{}`. Missing values are kept at their place: a missing string in a string array, and `[]` or a missing value (`<missing>`) in a cell array.

**Returns:** with `'info'` or `'dump'`, a struct or a struct array; with `'data'` and `'json_file'`, the file name; otherwise the converted text. The value of the field is returned as stored in the file: a JSON string as char, a number as double, and `true` or `false` as logical (in a string array, every value as a string); a JSON `null` returns the input. JSON numbers are doubles: integers beyond 2^53 may be rounded, and negative zero is written as `0`.

### Validation: `convertu.check_classification`

```matlab
ok = convertu.check_classification(x)
```

Validate a classification, e.g., one decoded with `jsondecode()` (read the file as below), as `check_classification()` does in pyconvertu, rconvertu, and ConvertU.jl. `convertu.cconv` checks its `'data'` with this function, so the rules and the messages are the same. Two shapes are accepted:

- a cell array of records with one struct with the field `metadata` and one with the field `sources` (the layout of a classification file, as `jsondecode()` reads it); elements that are not objects are allowed (`convertu.cconv` ignores them and leaves them out of a written file), and a struct array is read as a cell array of its elements;
- a scalar struct with the fields `records`, `metadata`, and `sources`; a record cannot have a field `metadata` or `sources`, which would make it a wrapper in the layout of a file, and records that are not objects are allowed (ignored and left out of a written file).

An object is a scalar struct or a `containers.Map` with char keys, which counts as a scalar struct everywhere: as the struct of the second shape, as an element of the first (with a key `metadata` or `sources`, it is that wrapper), as a record (its `regex` counts), and as metadata ([The Classification Format](#the-classification-format)). A `containers.Map` with other keys is not an object.

`metadata` must be a non-empty struct (or a non-empty n-by-2 cell array {key, value}, or a non-empty `containers.Map` with char keys), `sources` a non-empty array of strings (a cell array of char, a string array, or a single char row vector), `records` a non-empty struct array or cell array, of which no record may have a field `metadata` or `sources` and at least one record must have a non-empty `regex`; no other fields are enforced. The field names are compared exactly, and a field whose value is `[]` (a JSON `null`) is present and fails a later check. The checks are made in the order of the table in [Warnings and Troubleshooting](#warnings-and-troubleshooting). Returns `true` or throws an error with the identifier `convertu:error`.

The checks are structural: they do not show that a file was decoded correctly, that the patterns compile or can be reached, that an input matches one record only, or that a classification survives a replay of `'dump'` unchanged. Classification files are UTF-8: read a file as bytes and decode them with `native2unicode(bytes, 'UTF-8')` before `jsondecode()`, as in the example below; `fileread`, also with `'Encoding', 'UTF-8'`, replaces a character outside the Basic Multilingual Plane (e.g., U+1F600) with U+001A in R2025b and R2026b, and the default encoding can change other characters before the validation and the conversion. `convertu.cconv('json_file', ...)` reads files as UTF-8 itself and rejects a file that is not valid UTF-8.

`jsondecode()` reads a JSON object and a JSON array that holds one object as the same value, a 1-by-1 struct. After `jsondecode()`, three inputs that the other versions reject are therefore accepted:

- an object given as `records` (`"records": {"regex": ...}`), read as one record;
- an array that holds one record, as an element of the layout of a file, read as that record;
- an array that holds one object, given as `metadata` (`"metadata": [{...}]`).

They cannot be told apart from valid input. Other JSON arrays given as `metadata`, and JSON objects given as `sources`, are errors, as in the other versions. Files read by `convertu.cconv('json_file', ...)` are not affected: its own JSON reader keeps arrays as cell arrays.

```matlab
f = fullfile(fileparts(which('convertu.cconv')), 'classification.json');
fid = fopen(f);
txt = native2unicode(fread(fid, Inf, '*uint8')', 'UTF-8');
fclose(fid);
disp(convertu.check_classification(jsondecode(txt)))
```

Output:

```text
   1
```

### Errors: `convertu:error`

Invalid inputs and files that cannot be read or written throw an error with the identifier `convertu:error`, which can be caught selectively with `try … catch err, if ~strcmp(err.identifier, 'convertu:error'), rethrow(err); end, … end`. It is the counterpart of `ConvertUError` in pyconvertu and ConvertU.jl and of the condition class `convertuError` in rconvertu.

## Warnings and Troubleshooting

mconvertu issues no warnings: an input that matches nothing is not an error and is returned unchanged, and a record whose `regex` Python would reject or that does not compile after the translation is skipped without notice. Invalid inputs throw an error with the identifier `convertu:error`.

### Errors (`convertu:error`)

| Message | Cause and remedy |
|---|---|
| options must be name-value pairs / option names must be text / unknown option '…' | Malformed name-value arguments of `convertu.cconv`: an odd number of arguments, a name that is not a char vector or a string, or a name other than `data`, `json_file`, `info`, `dump`, `to`, or `text` (in any case). |
| \`info\` must be true or false / \`dump\` must be true or false | The flag is not `true`, `false`, `1`, or `0`. |
| \`json_file\` must be a file name | `'json_file'` is not a char row vector or a non-empty string scalar. |
| \`to\` must be a non-empty string | A conversion was requested without a field: `'to'` is absent, empty, `<missing>`, or not text, in a call without `'info'` or `'dump'` that does not write `'data'` to `'json_file'`. |
| \`text\` must be a char row vector, a string array, or a cell array of char | `'text'` is of another type, e.g., a number, a char matrix, or a cell array with a number or a nested cell array. |
| Classification file not found: … / Unable to read …: … / Invalid JSON in …: … | `'json_file'` does not exist, cannot be read, is not valid JSON, is not valid UTF-8, or contains `NaN` or `Infinity` (`Invalid JSON in …: NaN is not valid JSON`, with the token as written). |
| Mapping JSON must be a list of objects | The file is valid JSON but not an array (e.g., a single record). |
| Unable to write to …: … | The file of `convertu.cconv('data', ..., 'json_file', ...)` cannot be written (e.g., its folder does not exist or is not writable, the file is read-only (`Permission denied`) or a folder, the disk is full, a symbolic link cannot be followed (`No such file or directory` or `Not a directory`) or leads through more than 40 links (`Too many levels of symbolic links`), or, under `matlab -nojvm`, it is a named pipe (`not a regular file (a named pipe is written only with Java)`) or a link that `isSymbolicLink` cannot resolve (`it is a symbolic link that cannot be resolved without Java`)), or a value of `'data'` cannot be written: a value that has no JSON form (the reason is one of the messages below), `NaN`, `Inf`, or `-Inf` (`NaN and Infinity are not valid JSON`), or text with an unpaired surrogate (`unpaired surrogate U+D800 cannot be encoded as UTF-8`). The text is built first and written to a temporary file in the same folder, which is renamed over the file, so an existing file is left unchanged; after a failure, the temporary file is removed where possible (a failure to remove it is not reported). |
| a value of class … cannot be written as JSON / complex numbers are not valid JSON | A field of `'data'` holds a value that has no JSON form, e.g., a function handle, a `containers.Map` whose keys are not char, or a complex number (also one that holds `NaN`). `'data'` is converted to the JSON form also when it is only used for the conversion; when it is written to a file, the message follows `Unable to write to …: `. |
| \`data\` must be a cell array or a struct / a struct \`data\` needs the fields \`records\`, \`metadata\`, and \`sources\` | `'data'` (or the argument of `convertu.check_classification`) is neither of the two accepted shapes ([The Classification Format](#the-classification-format)), or a scalar struct lacks one of the three fields (the field names are compared exactly). |
| exactly one \`metadata\` / exactly one \`sources\` | The cell array (or struct array) has no or several `metadata` or `sources` entries (an element that is a `containers.Map` with such a key counts). |
| \`metadata\` must be a non-empty struct / \`sources\` must be a non-empty array of strings | The metadata is empty or not a struct (an n-by-2 cell array or a `containers.Map` with char keys is accepted), or the sources are empty or not strings (a single char row vector is accepted). |
| need at least one record | The classification has no records (or `records` is not a struct array or a cell array). |
| a record cannot have a \`metadata\` or \`sources\` key | A record of the struct shape has a field (or, as a `containers.Map`, a key) `metadata` or `sources`, which would make it a wrapper in the layout of a file. |
| at least one record needs non-empty \`regex\` | No record has a pattern. |

## Limitations

- **Patterns, not a dictionary.** The conversion is as good as the regular expressions: a misspelling or a variant they do not cover is returned unchanged, and an ambiguous name goes to the record that takes it (*Korea* gives `KOR`, *Congo* gives `COG`). There is no fuzzy matching and no transliteration (*Chekhiya* is returned unchanged).
- **Current countries only.** The bundled classification is the current ISO 3166-1 list. Names of former countries are returned unchanged (*Czechoslovakia*, *Yugoslavia*, *USSR*) or matched to a current country where a pattern takes them (*East Germany* gives `DEU`); check historical data before converting it.
- **Seven languages.** Names are recognized in English, French, Spanish, Russian, Czech, Arabic, and Chinese ([Example 2](#2-names-in-seven-languages)); a name in another language is returned unchanged unless a pattern takes its spelling (*Litauen* gives `LTU`, *Deutschland* is returned unchanged).
- **Normalization.** Only NFC and outer whitespace are normalized; inner whitespace, punctuation, and compatibility forms (e.g., full-width letters) are left to the patterns.
- **Regular-expression dialects.** The same pattern can behave differently in Python's `re`, PCRE2 (R, Julia), ICU (Stata's `cconv`), and MATLAB's `regexp`, e.g., `\b`, `\u` escapes, word characters, or special case folds; the portable subset of [The Classification Format](#the-classification-format) avoids most of these differences. mconvertu translates the constructs that MATLAB reads differently ([Regular Expressions](#regular-expressions)); special case folds, ASCII scopes, and characters above U+FFFF can still differ ([MATLAB-Specific Differences](#matlab-specific-differences)). In GNU Octave, the classes `\w`, `\d`, and `\s` are those of Python up to the Unicode version, and patterns are checked as Python checks them, with a few exceptions, e.g., a lookbehind of alternatives of different lengths and case folding under the ASCII flag ([GNU Octave](#gnu-octave)).

## Regular Expressions

The patterns are Python `re` patterns. MATLAB's `regexp` reads some constructs differently, so the package translates patterns when it reads a classification. The table describes the native `regexp` translation:

| Python | MATLAB | Why |
|---|---|---|
| `\xhh`, `\uhhhh`, `\Uhhhhhhhh`, `\N{name}`, octal `\0`, `\101` | `\x{...}` | MATLAB reads `\xe9c` as one code; it has no `\u`, `\U`, or `\N{}` |
| `\b`, `\B` | lookarounds with Python's `\w` | `\b` is a backspace in MATLAB |
| `\A`, `\Z` | `^`, `$` | |
| `\w`, `\W`, `\s`, `\S` | classes that add the characters Python counts | Python's `\w` also takes the numeric characters of the categories No and Nl (², ¼, Ⅻ, …) and the letters new in Unicode 16 (for R2025b); Python's `\s` also takes U+001C–U+001F |
| `\<`, `\>` | `<`, `>` | word boundaries in MATLAB, literal in Python |
| `(?P<name>...)`, `(?P=name)`, `(?#...)` | `(?<name>...)`, `\k<name>`, removed | Backreferences use Java when available (see below) |

In GNU Octave, whose `regexp` is PCRE, the translation is written for PCRE instead ([GNU Octave](#gnu-octave)). The native engines match the translations with `regexp(..., 'once', 'ignorecase', 'dotexceptnewline', 'emptymatch')`: as in Python, a match that consumes no characters counts, so a lookaround such as `(?=a)` matches `a`, and `^$` matches the empty input.

**Backreferences.** In MATLAB with Java, a rule containing a numbered or named backreference uses `java.util.regex.Pattern` instead of `regexp`. It remembers the last successful iteration of a repeated capture. For example, `^(i)+\1$` matches `iIi`. A capture in a lookahead can also be used later: `^(?=([iI]))\1$` matches `i`. The case setting at each reference determines the comparison: `^(?-i:(İ))\1$` matches `İi`, but `^(i)(?-i:\1)$` does not match `iİ`. The same examples work in GNU Octave. A literal `更` (U+F901) in `^(更)\1$` does not match `ſſ` (long s). NFC applies only to the input.

The name of a capture does not change the comparison. For example, `^(?P<σ>.)(?P=σ)$` matches `iİ` but not `ſs`. At a backreference, U+0345 (a combining mark) differs from Greek iota, and the ligatures U+FB05 and U+FB06 are distinct. For a rule with a backreference, MATLAB also supplies 129 case pairs added in Unicode 11 through 15 that Java 11 does not recognize. For example, `^(.)\1$` matches the Georgian letters U+10D0 and U+1C90 together. This applies to `\w` and `[\w]` as well. Other Unicode properties still depend on the engine's version.

The first character can match a range even when the second character would fail the backreference. For example, `^([İ-ſ])\1$` matches `Ss` and `ſſ` but not `ſs`. The range includes long s, so it admits `S` and `s` as well. The reference compares the lowercase forms of the captured and repeated characters, and `ſ` and `s` have different lowercase forms. By contrast, `^(ß)\1$` matches both `ẞß` and `ßẞ`.

MATLAB tests a literal or a range against its Unicode case partners before applying negation. With Java, it uses the original code points to determine which letters are in a non-ASCII interval. For example, `^[K-Å]$` includes the Kelvin sign and the Angstrom sign and their case partners. It accepts `k` and `Å`, rejects `S`, and `^[^K-Å]$` does the reverse. Native `regexp` can widen this interval under `ignorecase`. For example, `^([ι-ϐ])\1$` matches `ββ`: the endpoint `ϐ` (U+03D0) admits the ordinary Greek beta. `^([^ι-ϐ])\1$` therefore rejects `ββ`. A literal `ﬆ` (U+FB06) admits `ﬅ` (U+FB05), but `^(ﬆ)\1$` still rejects a mixed pair of the two ligatures.

In MATLAB with Java, `^(.)(?<=\1)\1$` matches `ii`. A named character, an eight-digit escape and a literal supplementary character each count as one character in the capture. In the lookbehind, the package checks the previous character against the capture. Use a simple one-character capture such as `(.)`, `(.{1})` or `((?:.))`; Java can reject references whose length it cannot determine. A conditional can test whether a group participated: `^(?:(i)|a)(?(1)\1|a)$` matches `ii` and `aa`, but neither `ia` nor `ai`.

The comparison uses a copy of the input for that rule only. If a MATLAB input contains characters above U+FFFF, the package translates that rule again for this input, assigning unused single UTF-16 units to those characters. This avoids an indexing error in Java's case-insensitive backreferences. If the input contains all 6,400 private-use characters in the basic multilingual plane, the package can still assign an emoji an unused nonword character from another range. An input that exhausts all suitable units raises an error. The bundled country classification has no backreferences.

These patterns, which Python rejects, are not used, and their records never match, as in Python:

- unknown escapes of ASCII letters and `\p{...}`;
- unbalanced brackets;
- unknown character names;
- `(?@...)` and `(??...)`, which MATLAB would run as code.

In GNU Octave, the translation for PCRE also rejects these patterns, which Python rejects and PCRE would run: a quantifier of variable width in a lookbehind (not in a lookahead inside it), a reference or a condition that names an open group, a group that is not defined, or a group of the same lookbehind, a range with `\w`, `\W`, `\s`, `\S`, `\d`, or `\D` at either end, an octal escape above `\377`, a group name that is not an identifier (as Python's `str.isidentifier()` with the Unicode 16.0 tables of `+convertu/private/id_data.txt`), `(?<name>...)`, global flags after the start, a quantifier after a comment or verbose whitespace that follows another quantifier or a `(` (`a+ ?` or `( ?:a)` in verbose mode), the global ASCII and Unicode flags together, a quantifier after an anchor, unknown extensions such as `(?|...)` and `(?R)`, and `(*VERB)` ([GNU Octave](#gnu-octave)). Other patterns that Python rejects can still run, in Octave those listed under [GNU Octave](#gnu-octave) and in MATLAB all those not in the first list, which is all that MATLAB checks, as in 1.0.0.

Character names for `\N{...}` are looked up in a table of the Latin, IPA, Greek, Cyrillic, punctuation, currency, and letterlike characters (`+convertu/private/unicode_names.txt`). Other names work only where MATLAB has Java (not in Octave).

## MATLAB-Specific Differences

mconvertu 1.2.0 follows pyconvertu 1.3.0 in its matching, its bundled classifications, and its file format. The differences are:

- **Namespace.** The functions are `convertu.cconv`, `convertu.convertu`, and `convertu.check_classification` ([Installation](#installation)). `help convertu` lists the functions of the namespace. After `import convertu.*`, the name `convertu` is also the alias `convertu.convertu`, so `help convertu` then shows the help of the alias, which begins with an overview of mconvertu. The namespace has no `Contents.m`, which would make MATLAB add its note *convertu is both a directory and a function*.
- **Return values.**
  - `'info'` returns a struct with `metadata` (an n-by-2 cell array) and `sources`, not a list of the two wrapper objects.
  - `'dump'` returns a struct array, which gives every record every key (`[]` where a record lacks one) and makes the keys valid field names; it is not a lossless copy of every classification ([The Classification Format](#the-classification-format)).
  - JSON arrays nested in values are cell arrays.
  - A field value is returned as stored, as in pyconvertu: a JSON number as a double (rconvertu and ConvertU.jl return text).
  - JSON numbers are doubles: `9007199254740993` is read as `9007199254740992`, and negative zero is written as `0` (pyconvertu writes `-0.0`).
- **Files.** The reader of `'json_file'` decodes UTF-8 strictly (`Invalid JSON in …: not valid UTF-8`), refuses `NaN` and `Infinity` (`Invalid JSON in …: NaN is not valid JSON`), skips a byte order mark, and keeps the last value of a key repeated in a record, as the other versions do. For `jsondecode()`, read the bytes and decode them with `native2unicode(bytes, 'UTF-8')`, as shown in [Validation](#validation-convertucheck_classification): MATLAB's `fileread` uses the default encoding unless it is given `'Encoding', 'UTF-8'`, and even then, in R2025b and R2026b, it replaces a character outside the Basic Multilingual Plane (e.g., U+1F600) with U+001A. A file is read on every call; its parsed form is cached by path and reused until the file's contents change.
- **Missing values.** A missing string in a string array, and `[]` or a missing value in a cell array, stay at their place, as the other versions keep `None`, `NA`, `nothing`, and `missing`.
- **`'data'` from `jsondecode()`.** A JSON object and a JSON array that holds one object both read as a 1-by-1 struct, so `'data'` and `convertu.check_classification` accept three such inputs that the other versions reject, e.g., `"records": {"regex": ...}` ([Validation](#validation-convertucheck_classification)). Files read with `'json_file'` are not affected. If the same key occurs more than once, use `'json_file'` to keep its last value. MATLAB's `jsondecode()` can rename duplicate fields before mconvertu receives `'data'`.
- **Regular expressions.** The following differences remain:
  - **Case folding:** mconvertu expands literals and ranges for 32 special case families in Python 3.12. For example, `[µ-µ]` admits both Greek `Μ` and `μ` in addition to the micro sign. A backreference still compares the captured spelling: `^([µ-µ])\1$` accepts `μΜ` but rejects `µμ`. Other letters and character properties can depend on the Unicode tables in MATLAB or Java.
  - **ASCII and Unicode scopes:** with Java, MATLAB uses `java.util.regex.Pattern` for explicit `a` or `u` flags even without a backreference. For example, `^(?a:k|s)$` rejects long s (`ſ`), `^(?a:(?u:s)|k)$` accepts it, and `^(?a:s)s$` accepts `sſ` but rejects `ſs`. Native `regexp` does not implement these scopes. To require an ASCII letter across engines, use `(?-i:[A-Za-z])`.
  - **Inline comments:** a backslash protects a closing parenthesis in a comment. For example, `^a(?#note\)rest)b$` matches `ab`. Separate adjacent tokens explicitly when a comment would otherwise change how a quantifier is read.
  - **Word and whitespace classes:** Python counts all Unicode numbers as word characters, including `²` and `¼`. With Java, `^[\W]$` rejects both and `^[^\W]$` accepts both. In rules handled by native `regexp`, MATLAB's own sets can still affect classes such as `[\S]`.
  - **Characters above U+FFFF:** with Java, `^.$` matches the single Deseret letter `𐐀` (U+10400), while `^..$` matches `𐐀z`. The package handles each such input separately; a neighboring row with ordinary text keeps its original matching behavior. Native `regexp` counts the two UTF-16 units separately. This can affect results without Java or if a MATLAB-specific expression cannot be translated. See [Regular Expressions](#regular-expressions).
- **Without Java (`matlab -nojvm`).** Writing with `'data'` and `'json_file'` uses Java ([The Classification Format](#the-classification-format)). Without it:
  - a rule with a backreference uses native `regexp`. References to repeated captures or captures in assertions or scoped groups may miss matches and select a later rule. Use MATLAB with Java or GNU Octave for such rules;
  - the temporary file is created in a new private folder `.<name>.<random>.tmp` in the folder of the file (made by `mkdir`, which fails for an existing name, so another name is taken, and made readable by the user only with `filePermissions` of R2025a or later), and it is renamed with `movefile`, which is not atomic: a program that reads the file meanwhile can find it missing for a moment;
  - a symbolic link is resolved as a whole by `isSymbolicLink` (R2024b or later), and a link that it cannot resolve, e.g., to a file that does not exist yet, or one whose text ends in `/`, is refused (`Unable to write to …: it is a symbolic link that cannot be resolved without Java`); a chain of more links than `isSymbolicLink` resolves (on macOS, 32 in R2025b and 33 in R2026b, instead of 40) is refused with `Too many levels of symbolic links`; a link to `/dev/stdout` or to `/dev/fd/N` can fail (e.g., when the standard output is a file, or with `No such file or directory` for another descriptor), since `isSymbolicLink` resolves it past `/dev/fd`;
  - a named pipe is refused (`Unable to write to …: not a regular file (a named pipe is written only with Java)`).

  A path in `/dev` or `/proc`, e.g., `/dev/null` or `/dev/stdout`, is written directly, as with Java (the real path of the folder is found with `cd`). GNU Octave, which has no Java here, writes with system calls instead and keeps the behavior with Java, also the atomic rename ([GNU Octave](#gnu-octave)).
- **NFC.** It is computed by mconvertu itself, without Java, with the tables of Unicode 16.0 (Python 3.14's `unicodedata`) in `+convertu/private/nfc_data.txt`. `tools/make_unicode_data.py` regenerates them, the name table, and the identifier table `id_data.txt` (the characters that may start and continue a Python identifier, used for group names in Octave).

`tests/test_mconvertu.m` checks:

- the bundled classification: every code and every name in the seven languages converts to its own entry, to any of the ten fields, also padded and decomposed, and in either order of the entries; the five ancillary classifications: their records, fields, and sources, every code and name into its own entry, and the writer byte for byte;
- unmatched text, missing values, and the output types;
- the JSON reader and writer (byte for byte), `\u` escapes and surrogate pairs (a lone surrogate is read but not written back), numbers as doubles, and the replay of `'dump'` shown in [The Classification Format](#the-classification-format);
- the translation of the regular expressions, including character names, word characters and digits (also inside `[...]`), patterns that are rejected and never run as code, and matches that consume no characters; in Octave, 68 patterns of the PCRE translation (conditions, lookbehinds, the ASCII and verbose flags, ranges, group names, octal escapes, quantifiers, and the dotted and dotless i) against the results of Python's `re`, and country names with a dotted or dotless I; and that calls leave the path and the current folder unchanged (in Octave, also a call from the package's own private folder) and use their own helpers when the current folder holds files named like them;
- `convertu.check_classification` and `'data'` in both shapes, with the same message for each kind of invalid classification (also a record with a field `metadata` or `sources`, and empty values other than `[]`), `containers.Map` objects with char keys (records, wrappers, the struct shape, and values) and with other keys, and the sources of `'info'` as a cell array;
- files: invalid UTF-8, `NaN` and `Infinity` (read and written), complex numbers, a byte order mark, repeated keys, 30 rewrites of a file of the same size within a second (the cache), elements and records that are not objects left out of a written file, `sources` written as an array also in an element that holds `metadata`, writes that fail (also after the temporary file was written, with a failure injected through the environment variable `MCONVERTU_TEST_FAIL`) and leave an existing file unchanged and no temporary file, and the caller's `lastwarn` kept; symbolic links written through, read-only files and folders refused, and permission bits kept; the temporary file readable by the user only while it holds the text, created only under a name that no file has (with a stub of `tempname` that always gives the same name, a file of that name keeps its bytes), and named with the first 50 characters of the name (names of 248 bytes, ASCII and not); links followed one at a time (40 links, but not 41; links that the system cannot follow and a final `/` refused); `/dev/null`, `/dev/fd/N` (which stands for the standard output sent to a file), and links to them written directly, `/dev/../<folder>/<file>` written through a temporary file, a named pipe written directly, and an atomic replace (a shell loop that polls the file while it is replaced 60 times never finds it missing or empty);
- the errors for files, `'to'`, `'text'`, `'info'`, and `'dump'`, and the output of `help convertu`.

Run it in MATLAB or from a shell:

```matlab
run('path/to/mconvertu/tests/test_mconvertu.m')
```

```sh
matlab -batch "run('path/to/mconvertu/tests/test_mconvertu.m')"
```

On MATLAB R2025b (Update 7), 549 checks pass and 69 Octave-specific checks are skipped. In GNU Octave 11.3, 605 checks pass and 8 are skipped ([GNU Octave](#gnu-octave)). Failed checks are listed by name, and a failure ends the run with an error. With the longer patterns of version 1.2.0, MATLAB R2025b (Update 7) itself sometimes ended a session with a fatal error of its background compiler (the LXE compiler thread) while the patterns were translated or the tests ran: in 7 of 24 sessions on the test Mac (in 8 of 20 before the translation kept the answers of its slowest step). Every session that completed gave the correct results, a new session usually succeeds, and GNU Octave was not affected. No session ended in 22 trials after `feature('lxe_mode', 'i')`, an undocumented setting of MATLAB that turns its compiler off for the session: entered before the first call, it makes MATLAB code slower (the first use of the bundled classification then takes about 32 s).

In version 1.2.0, on 16,266 inputs converted into the 103 fields of the six bundled classifications (265,367 conversions), mconvertu in MATLAB R2025b and in GNU Octave 11.3 gave the same results as pyconvertu 1.3.0, rconvertu 1.3.0, ConvertU.jl 1.1.0, and Stata's `pyconvertu` 1.5.0 and `cconv` 1.2.0. On 122,025 conversions with the bundled classification (into each of its eight fields) and twelve other classification files of the author's Stata collection (not shipped with mconvertu), mconvertu (MATLAB R2025b and R2026b) and pyconvertu 1.2.0 gave the same results.

## GNU Octave

mconvertu runs in GNU Octave 11 (tested with Octave 11.3 on macOS, Apple silicon) from the same folder as in MATLAB: one `+convertu` namespace with the same functions and files. The code detects the runtime once (`exist('OCTAVE_VERSION', 'builtin') == 5`, kept by the private helper `is_octave_`) and takes another branch only where Octave must differ: text as UTF-8 instead of UTF-16, regular expressions for PCRE, and system calls instead of Java for writing files. Both runtimes now convert `İtaly` and `ıtaly` to `ITA` and `ſlovakia` (with a long s) to `SVK`. The differences:

- **Text is UTF-8.** Octave stores text as UTF-8 bytes, MATLAB as UTF-16 code units. mconvertu reads Octave text as code points where it needs them (NFC, the whitespace of `str.strip()`, the `\u` escapes of JSON, a strict check of UTF-8, and the first 50 characters of the name of a temporary file), so the results are those of MATLAB. A character above U+FFFF counts as one character for `.` and quantifiers, as in Python. A lone surrogate read from a JSON file (`"\ud800"`) is kept as its three bytes and cannot be written back (`unpaired surrogate U+D800 cannot be encoded as UTF-8`, as in MATLAB). A char row vector of `'text'` that is not valid UTF-8 matches nothing and is returned unchanged, and text in `'data'` that is not valid UTF-8 is not written (`Unable to write to …: text is not valid UTF-8`).
- **Text types and syntax.** Octave has no string arrays and no missing text values, no name=value syntax, and no `import`: pass `'text'` as a char row vector or a cell array of char, and call `convertu.cconv('to', 'iso3', 'text', {...})`. The [examples](#examples) run in Octave with cell arrays in place of string arrays, e.g., `{'Czechia'; 'Slovaquie'}`, and with `disp` of the results in place of `table` (Examples 1 and 2), which Octave does not have; Octave shows the output in another layout. `help convertu` does not list the functions of the namespace in Octave; `help convertu.cconv` and `help convertu.convertu` show their help.
- **Private functions.** Octave does not look up the private functions of a namespace, so each call of `convertu.cconv` puts the `+convertu/private` folder of its own copy at the front of the path and restores the path at the end, also after an error. The helpers (all named with a final underscore, e.g., `nfc_` and `json_read_`) are those of the copy that is called, even with two copies on the path or with a current folder that holds files named like the helpers (e.g., the private folder of another copy, which Octave would search before the path: the call then runs in its own private folder and returns to the caller's folder, also after an error, and relative file names still refer to the caller's folder), nothing is left on the path after a call, a call from the copy's own private folder, which Octave already searches first as the current folder, leaves the path as it is, and `pkg unload mconvertu` leaves no folder behind. This costs about 5 ms per call. `convertu.check_classification` does not use the helpers.
- **Regular expressions.** Octave's `regexp` is PCRE2 in UTF-8 mode, where `\w`, `\d`, and `\s` are ASCII. The translation ([Regular Expressions](#regular-expressions)) writes them as Python reads them, with Unicode properties: `\w` as `[\p{L}\p{N}_]`, `\d` as `\p{Nd}`, `\s` as the characters of `str.isspace()`, and `\W`, `\D`, and `\S` as their complements, also inside `[...]` (a class with `\W` or `\S` becomes a group, e.g., `[a\W]` becomes `(?:[a]|[^\p{L}\p{N}_])`). Under the ASCII flag, `(?a)` or `(?a:...)`, PCRE's own ASCII `\w`, `\d`, and `\s` are used, also in `\b` and `\B`. Further, `\v` is a vertical tab, `\A` and `\Z` become `\A` and `\z`, a character above U+FFFF is one `\x{...}`, also inside `[...]`, named groups become numbered groups (Octave renames named groups), `(?P=name)` and `\1` become `\g{1}`, which also works inside a group, and a condition `(?(name)...)` refers to the group by number. A quantifier in a lookahead inside a lookbehind is kept, as in Python. In verbose mode, `(?x)` or `(?x:...)`, whitespace and `#` comments outside `[...]` are removed before PCRE sees the pattern, and the flags `a`, `u`, and `x` are not passed on; as in Python, a `\` in a comment, `#...` or `(?#...)`, takes the next character with it, also a line end or a `)`, so that the comment runs to the next line end or unescaped `)` (a final `\` is rejected), and removed text still separates tokens: a quantifier after it does not become the lazy or possessive form of a quantifier before it (`a+ ?` is rejected, as in Python), and `( ?:a)` is a `(` followed by a quantifier (rejected), not `(?:a)`. A group name must be an identifier as for Python's `str.isidentifier()`, which the table `+convertu/private/id_data.txt` gives for Unicode 16.0 (Python 3.14; Python 3.12, with Unicode 15.0, rejects a name with a character that is new in Unicode 16.0). A quantifier `{m,n}` is written in full (`{,n}` as `{0,n}`), a `{` that Python reads as a character becomes `\{`, `\+` and `\*` are written as `\x{2b}` and `\x{2a}`, and a possessive `+` after `{m}` in a lookbehind is dropped, since Octave would rewrite a lookbehind that holds `+` or `*` (with a warning). The translation rejects the patterns listed under [Regular Expressions](#regular-expressions), but it does not check everything Python checks: a lookbehind of alternatives or conditional branches of different lengths, e.g., `(?<=a|bc)`, which Python rejects, compiles in PCRE2, as in MATLAB; `(?<=(?:a*){0})`, which Python accepts (width 0), is rejected. The translation now rejects `\B` on empty text after trimming, as in Python 3.12. In an earlier test on 82,080 pattern-text pairs (16,416 for each of five seeds: about 100 constructed and 4,000 random patterns, each with four texts), Octave and Python 3.12 (`re.IGNORECASE`) agreed on the validity of the pattern and on the match for 81,998; the other 82 fall under these exceptions. The sample covers the generated constructs, not every pattern. With the same Unicode version, the classes are those of Python: PCRE2 10.49 (Unicode 17.0) and Python 3.15 agree on every code point for `\w`, `\d`, and `\s`, while Python 3.14 (Unicode 16.0) does not count the 4,657 word characters and 10 digits that are new in Unicode 17.0. Octave uses PCRE2's case folding for pairs such as `ſ` and `s`, `ẞ` and `ß`, and `ς` and `σ`. In MATLAB the translation adds these partners to literals and ranges before matching. Python also treats i, I, İ, and ı as one letter, and PCRE2 does not: the translation writes a literal i, I, İ, or ı as `[iIİı]`, and a class that holds one of them, kept as written (with a literal `^` written as `\x{5e}`, so that it stays literal when `\W` or `\S` is taken out of the class) so that no hyphen forms a new range, as `(?:[...]|[iIİı])`, or `(?:(?![iIİı])[^...])` if negated, unless case is not ignored (`(?-i:...)`) or the ASCII flag is on, where Python does not fold them either; at a case-insensitive Unicode backreference, `İ` compares like `i`, but `ı` compares only like itself. For an ASCII-only backreference, `\N{LATIN SMALL LETTER E WITH ACUTE}` counts as one character, just like `é`. For example, `^(\N{LATIN SMALL LETTER E WITH ACUTE})(?a:\1)$` accepts `éé` and `ÉÉ` but rejects `éÉ`. The first letter matches without regard to case; the second must repeat the exact non-ASCII letter. `^((?:é|a){1})(?a:\1)$` also accepts `aA`, since the ASCII letters are compared without regard to case. The same comparison applies to `^(é{1}?)(?a:\1)$`, `^(é{1}+)(?a:\1)$`, and `^(é{01})(?a:\1)$`. Each capture consumes exactly one letter. If the entire rule ignores case, an ASCII-only backreference can compare a capture of any length: only `A`–`Z` are converted to lowercase for that comparison. If the rule also contains a case-sensitive scope, PCRE may still fold non-ASCII letters in longer captures or in expressions not recognized as a single character.
- **Speed.** Octave's `regexp` compiles a pattern again for each string of a cell array, so matching is slower than in MATLAB: with the bundled classification of version 1.2.0, about 14 ms per string and field (343 s for 24,990 conversions, against about 185 s, or 7.4 ms each, in MATLAB R2025b, on the same Mac), and about 44 ms for a single call (about 8 ms in MATLAB), including about 5 ms for the path of the private functions (a few ms more when the current folder holds files named like the helpers). The patterns for seven languages are much longer than those of versions 1.1.x, with which a string and field took about 1.4 ms in Octave and 0.07 ms in MATLAB; in MATLAB, the first use of the bundled classification in a session also takes about 17 s, the time to translate its patterns.
- **Writing files.** Writing with `'data'` and `'json_file'` uses system calls instead of Java, with the same effect ([The Classification Format](#the-classification-format)): `mkstemp` creates the temporary file, readable by the user only, and `link(2)` gives it its name `.<name>.<random>.tmp`, which fails if a file has that name, so an existing file is never opened (on a file system without hard links, the file of `mkstemp` is used under its own name, `.<name>.XXXXXX`); `chmod(1)` gives it the mode of a new file or the permission bits of the file it replaces; and `mv(1)` renames it over the file atomically, by `rename(2)` (Octave's `rename` and `movefile` remove the file first, so they are not used). Links are followed one at a time with `lstat` and `readlink`, the real path of the folder is found with `canonicalize_file_name` (`realpath(3)`), and a named pipe is told apart with `stat`. Writing in Octave needs `chmod` and `mv` (macOS or Linux); it was tested on macOS. As Octave notes even disabled warnings in `lastwarn` (e.g., of text compared with a number), every call of `convertu.cconv` in Octave, the first one too, takes a copy of the caller's `lastwarn` before anything else and restores it at the end, and only a warning of writing or closing the file counts as a failed write.
- **Tests.** From the package folder, `octave-cli -qf --eval "addpath(fullfile(pwd,'tests')); test_mconvertu"` runs the suite: 605 of the 613 checks pass. The other 8, which test string arrays (3), missing values (3), and MATLAB's `help` listing of the namespace and `import` (2), are skipped and listed by name.

In version 1.1.0, on 3,388 inputs converted into each of the eight fields of the bundled classification (27,104 conversions: every code and English or French name, a padded and, where it differs, a decomposed form of each, 17 unmatched strings, and 772 non-ASCII strings, among them the Czech, Russian, and Chinese names and characters above U+FFFF), mconvertu in Octave 11.3 gave the same results as pyconvertu 1.2.0, rconvertu 1.2.0, and ConvertU.jl 1.0.0. In MATLAB R2025b and R2026b, 8 conversions differed: those of *ſlovakia* (with a long s), which only the special case folds match ([MATLAB-Specific Differences](#matlab-specific-differences)). The inputs do not include names with a dotted or dotless I: on *İtaly*, *ıtaly*, *FİNLAND*, and *İndia*, Octave gave ITA, ITA, FIN, and IND, as pyconvertu, and MATLAB returned them unchanged. Version 1.1.2 gives the same four codes on both runtimes. `'info'` and `'dump'` gave the same values, and a file with `\u` escapes and surrogate pairs, read and written back, the same bytes in Octave, MATLAB, Python, R, and Julia.

## Correspondence with Other Versions

| Feature | Python (pyconvertu 1.3.0) | R (rconvertu 1.3.0) | Julia (ConvertU.jl 1.1.0) | MATLAB (mconvertu 1.2.0) | Stata (`pyconvertu` 1.5.0 / `cconv` 1.2.0) |
|---|---|---|---|---|---|
| convert | `cconv(to=, text=)` | `cconv(to =, text =)` | `cconv(to =, text =)` | `convertu.cconv('to', …, 'text', …)` | `pyconvertu var, to() generate()` / `replace` / `print` (`cconv` alike) |
| metadata and sources | `info=True` | `info = TRUE` | `info = true` | `'info', true` | `__info` |
| records | `dump=True` | `dump = TRUE` | `dump = true` | `'dump', true` | `__classification, to()` (the values of one field) |
| another classification | `json_file`, `data` | `json_file`, `data` | `json_file`, `data` | `'json_file'`, `'data'` | `from()` |
| write a classification | `data` + `json_file` | `data` + `json_file` | `data` + `json_file` | `'data'` + `'json_file'` | `pyconvertu __dump, to()` (from data in memory; `cconv __dump` only displays the records) |
| validate | `check_classification()` | `check_classification()` | `check_classification()` | `convertu.check_classification()` | — |
| errors | `ConvertUError` | `convertuError` (condition) | `ConvertUError` | `convertu:error` | Stata errors (e.g., 198, 7102) |
| regex engine | Python `re` | PCRE2 (`perl = TRUE`, always on) | PCRE2 | MATLAB `regexp` (translated); PCRE2 in Octave (translated) | Python `re` / ICU |

All versions match the NFC form of the input without outer whitespace, case-insensitively, and without a multiline flag; they take the first matching record (a zero-width match counts) and return unmatched text unchanged. They give the same results on every code and every name in the seven languages of the bundled classification and of the five ancillary ones, converted into each of their fields, in NFC, NFD, and padded form, and on unmatched text; other inputs and classifications can meet the dialect differences listed under Limitations. The five ancillary classifications (languages, currencies, and three sets of country groups) are shipped with every version and are read with `json_file`. The Python, R, Julia, and MATLAB versions also share the rules for `data` (those of `check_classification()`, with the same messages up to the name of the type), for files (UTF-8 only; `NaN` and `Infinity`, which are not JSON, are refused when reading and writing; a key repeated in a record keeps its last value; elements that are not objects are left out of a written file; a failed write leaves an existing file unchanged), for `to` (a non-empty string), and for missing values in `text` (kept), and their writers reproduce the bundled classification files byte for byte. In Stata, an empty string is the missing value of a string variable, and both commands leave it unchanged. They differ in how numbers are kept: pyconvertu and mconvertu return a field value as stored (a JSON number as a number), rconvertu and ConvertU.jl as text, and the writers may spell the same number differently (e.g., `1e-08` in Python, `1.0e-8` in Julia).

## What's New in 1.2.0

The bundled classification is the updated ISO 3166-1 list with names in seven languages: English, French, Spanish, Russian, Czech, Arabic, and Chinese. Spanish (`name_es`) and Arabic (`name_ar`) are new fields, and the regular expressions now recognize the names in all seven languages, not only the English and French ones: *Alemania*, *Германия*, *Německo*, *ألمانيا*, and *德国* all give `DEU`. The codes are the same, and every English and French name of version 1.1.6 still gives its own record. Some names follow the current sources (e.g., *Česko* is the Czech name of Czechia), and the file lists four sources.

The patterns use one syntax for all versions: literal characters instead of escapes, `[0-9]`, a written-out class instead of `\W`, and look-aheads that keep names of rivers, gulfs, lakes, and cities from matching (*Niger River* and *Mexico City* are returned unchanged). They give the same results in Python's `re`, in PCRE2 (R, where `perl = TRUE` is always on, and Julia), in MATLAB's `regexp` and in GNU Octave, neither of which needs a setting, and in Stata. Five ancillary classifications in the same format are shipped with the package: languages (ISO 639), currencies (ISO 4217), and the country groups of the United Nations (M49), the International Monetary Fund, and the European Union; read them with `'json_file'`. The functions and their options are unchanged.

### Changes in 1.1.6 and 1.1.4

Version 1.1.6 had a new cover image (`resources/mconvertu.png`, with a small copy for GNU Octave in `doc/mconvertu.png`); the code, the bundled classification, and the results were unchanged. Version 1.1.4 gave six long country names used by the International Monetary Fund their own codes (e.g., *Mauritania, Islamic Republic of* gives `MRT`), returned the regional aggregate *Sub-Saharan Africa (excluding high income)* unchanged, and narrowed the regular expressions of six countries.

### Changes in 1.1.2

In MATLAB with Java, `\N{DESERET CAPITAL LETTER LONG I}` now matches `𐐀`, and `\v` means a vertical tab even inside an ASCII-only group. GNU Octave now distinguishes case flags from literal class members such as `[(?-i]`. Zero repetitions and assertions do not increase the length of a capture. For example, `^(?-i:(.x{0}))(?a:\1)$` accepts `éé` and rejects `éÉ`.

MATLAB now matches the four forms of `i` as in pyconvertu and GNU Octave, including in classes and ranges. On both runtimes, a backreference in a case-insensitive pattern compares `İ` like `I` and keeps `ı` distinct. `Guinea-Bİssau` gives `GNB` instead of `GIN` in MATLAB. See Example 5 for a case-sensitive exception.

In MATLAB, `^[^^]$` matches a single `i`, `I`, `İ`, or `ı` but not `^`. The second caret is a literal, not another negation. In verbose mode (`(?x)`), parentheses inside a line comment do not change a surrounding case-sensitive group. MATLAB with Java and GNU Octave now match `^(i)+\1$` on `iIi` and `^(?-i:(İ))\1$` on `İi`. Both reject long s (`ſ`) under `^(?a:[a-z])$`. Both now reject `^\B$` on empty text, as in Python 3.12. For an ASCII letter across engines, use `(?-i:[A-Za-z])`.

### Changes in 1.1.0

Version 1.1.0 adds GNU Octave 11 (tested with Octave 11.3) in the same package: one namespace `convertu` with the same functions and files, which detect the runtime once and differ only where Octave must. In MATLAB, the results are those of 1.0.0; the full list is in [CHANGELOG.md](CHANGELOG.md).

- Octave text as UTF-8: NFC, the whitespace of `str.strip()`, the `\u` escapes of JSON (a surrogate pair is one character) and a strict check of UTF-8 when reading and writing work with code points.
- Python `re` patterns translated for PCRE, Octave's `regexp`, with `\w`, `\d`, and `\s` as Python reads them, characters above U+FFFF as one character, the dotted and dotless i folded as in Python, verbose mode, and the patterns listed under [Regular Expressions](#regular-expressions) rejected, as in Python, with the exceptions listed under [GNU Octave](#gnu-octave).
- Safe writes with system calls instead of Java, with the behavior of the Java version (an exclusive temporary file renamed atomically over the destination).
- Helpers of the copy that is called, also with two copies on the path or a current folder that holds files named like them.
- Tests (`tests/test_mconvertu.m`, 408 checks): on MATLAB R2025b and R2026b, 338 pass and the 70 checks of the PCRE translation, the dotted and dotless I, and the private folder are skipped; in Octave 11.3, 400 pass and 8 that need string arrays, missing values, MATLAB's `help` listing of the namespace, or `import` are skipped. On 27,104 conversions, Octave gave the results of pyconvertu, rconvertu, and ConvertU.jl.
- An Octave package (`mconvertu-1.1.0.tar.gz`, attached to the GitHub release) for `pkg install`.

Version 1.0.0 (2026-12-04) was the first release, tested with 325 checks: the MATLAB version of pyconvertu 1.2.0, rconvertu 1.2.0, ConvertU.jl 1.0.0, and Stata's `pyconvertu` 1.4.2 and `cconv` 1.1.2; the full list is in [CHANGELOG.md](CHANGELOG.md).

- `convertu.cconv`, its alias `convertu.convertu`, and `convertu.check_classification` in the namespace `convertu`, with the bundled ISO 3166-1 classification of the other versions.
- Matching in NFC without outer whitespace, with its own NFC (Unicode 16.0 tables, no Java), and a translation of Python `re` patterns for MATLAB's `regexp` (a match that consumes no characters counts, as in Python).
- The rules of the other versions for `'data'` (those of `convertu.check_classification`, with the same messages), for files, for `'to'`, for `'info'` and `'dump'` (`true`, `false`, `1`, or `0`), and for missing values in `'text'` (kept).
- A JSON reader that reads UTF-8 strictly, refuses `NaN` and `Infinity`, and keeps the keys and their order (a key repeated in a record keeps its last value), with a cache that is reused until the file's contents change, and a writer that writes as Python's `json.dump(..., ensure_ascii=False, indent=2)`, so the bundled file is written back byte for byte, and that writes a temporary file in the same folder (created exclusively and readable by the user only while it holds the text) and renames it over the destination atomically, so a failed write leaves an existing file unchanged.

## Citing

If you use mconvertu in your work, please cite the version of the package you used:

mconvertu, version 1.2.0: From/to Classification Converter [MATLAB package]. [Source repository](https://github.com/econcz/mconvertu).

```bibtex
@manual{mconvertu,
  title   = {mconvertu: From/to Classification Converter},
  author  = {Bolotov, I.},
  note    = {MATLAB package version 1.2.0},
  url     = {https://github.com/econcz/mconvertu}
}
```

## Acknowledgments

The preparation of versions 1.0.0, 1.1.0, and 1.2.0 — code, tests, and documentation — was assisted by Claude (Anthropic), an AI assistant.

OpenAI ChatGPT assisted with testing, cross-language comparisons, and documentation for version 1.1.2.

## License

MIT License — see the [LICENSE](LICENSE) file.
