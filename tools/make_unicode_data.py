"""Write the Unicode tables of mconvertu from Python's unicodedata.

    python3 tools/make_unicode_data.py

writes +convertu/private/nfc_data.txt (canonical combining classes, full
canonical decompositions, primary composites, and the code points an NFC
check must look at) and +convertu/private/unicode_names.txt (the names that
`\\N{...}` in a regular expression may use: Latin, IPA, and spacing modifier
letters, combining marks, Greek, Cyrillic, Latin Extended Additional, general
punctuation, currency, and letterlike symbols), and
+convertu/private/id_data.txt (the code points that may start and continue a
group name, as Python's str.isidentifier(), for GNU Octave). Hangul syllables
are handled algorithmically and are left out of the NFC tables. The Unicode
version is that of the Python running the script; it is written into the
files.
"""
import os
import sys
import unicodedata as ud

HERE = os.path.dirname(os.path.abspath(__file__))
OUT  = os.path.join(HERE, "..", "+convertu", "private")
HANGUL = range(0xAC00, 0xD7A4)
CPS    = [c for c in range(0x110000) if not 0xD800 <= c < 0xE000]


def ranges(items):
    """[(start, end, value)] runs of consecutive code points, same value."""
    out = []
    for c, v in items:
        if out and c == out[-1][1] + 1 and v == out[-1][2]:
            out[-1][1] = c
        else:
            out.append([c, c, v])
    return out


def main():
    ver  = ud.unidata_version
    ccc  = ranges((c, ud.combining(chr(c))) for c in CPS
                  if ud.combining(chr(c)))
    dec, comp = [], []
    for c in CPS:
        if c in HANGUL:
            continue
        d = ud.normalize("NFD", chr(c))
        if d != chr(c):
            assert len(d) <= 4, hex(c)
            dec.append([c] + [ord(x) for x in d] + [0] * (4 - len(d)))
        m = ud.decomposition(chr(c))
        if m and not m.startswith("<"):
            parts = [int(x, 16) for x in m.split()]
            if len(parts) == 2 and ud.normalize("NFC", chr(c)) == chr(c):
                comp.append([parts[0], parts[1], c])
    second = {b for _, b, _ in comp} | set(range(0x1161, 0x1176)) \
                                     | set(range(0x11A8, 0x11C3))
    unsafe = ranges((c, 1) for c in CPS
                    if ud.combining(chr(c)) or c in second
                    or ud.normalize("NFC", chr(c)) != chr(c))
    with open(os.path.join(OUT, "nfc_data.txt"), "w", newline="\n") as f:
        f.write(f"# Unicode {ver} NFC tables of mconvertu, written by "
                f"tools/make_unicode_data.py "
                f"(Python {sys.version.split()[0]})\n")
        for name, rows in (("ccc", ccc), ("dec", dec), ("comp", comp),
                           ("unsafe", [r[:2] for r in unsafe])):
            f.write(f"{name} {len(rows)} {len(rows[0])}\n")
            f.write("".join(" ".join(map(str, r)) + "\n" for r in rows))
    blocks = [(0x0000, 0x036F), (0x0370, 0x03FF), (0x0400, 0x052F),
              (0x1E00, 0x1EFF), (0x2000, 0x206F), (0x20A0, 0x20CF),
              (0x2100, 0x214F)]
    names = [(c, ud.name(chr(c), "")) for a, b in blocks
             for c in range(a, b + 1)]
    with open(os.path.join(OUT, "unicode_names.txt"), "w",
              newline="\n") as f:
        f.write(f"# Unicode {ver} character names for \\N{{...}}, written by "
                f"tools/make_unicode_data.py\n")
        f.write("".join(f"{c:04X}\t{n}\n" for c, n in names if n))
    first = ranges((c, 1) for c in CPS if chr(c).isidentifier())
    other = ranges((c, 1) for c in CPS if ("a" + chr(c)).isidentifier())
    with open(os.path.join(OUT, "id_data.txt"), "w", newline="\n") as f:
        f.write(f"# Unicode {ver} identifier tables of mconvertu (first and "
                f"other characters of str.isidentifier()), written by "
                f"tools/make_unicode_data.py\n")
        for name, rows in (("first", first), ("other", other)):
            f.write(f"{name} {len(rows)} 2\n")
            f.write("".join(f"{a} {b}\n" for a, b, _ in rows))
    print(ver, "ccc", len(ccc), "dec", len(dec), "comp", len(comp),
          "unsafe", len(unsafe), "names", sum(1 for _, n in names if n),
          "first", len(first), "other", len(other))


if __name__ == "__main__":
    main()
