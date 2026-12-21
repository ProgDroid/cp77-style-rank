"""Finds which script functions call a given one in the game's own compiled scripts.

    py tools/redscript_callers.py "<game>/r6/cache/final.redscripts" "UseItem;GameObjectItemID" ...

Use it when a hook never fires although its name is right: the callers show whether the game takes
another route. It reads the installed game, so it answers for the patch being played, which the
decompiled scripts may not. A name is a function's full name, with or without "Class::".

The bundle, as in the redscript project: a header with tables of (offset, count, hash), then
definitions of 20 bytes each: name, parent, data offset and data size, then a type and three flags.
A caller is any function whose code holds the 4 bytes of the target's index, so a rare false match
is possible: check a surprising one in the decompiled scripts.
"""

import struct
import sys
from pathlib import Path

FUNCTION = 5  # the type of a function's definition


def find_tables(data: bytes) -> list[tuple[int, ...]]:
    """The tables start at the first run of six (offset, count, hash) with rising offsets."""
    words = struct.unpack_from("<40I", data, 0)
    for start in range(1, 20):
        tables = [words[start + 3 * i : start + 3 * i + 3] for i in range(6)]
        inside = all(0 < table[0] < len(data) for table in tables)
        if inside and all(a[0] < b[0] for a, b in zip(tables[:5], tables[1:])):
            return tables
    sys.exit("No tables found: not a script bundle, or its layout has changed.")


def main() -> None:
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    data = Path(sys.argv[1]).read_bytes()
    if data[:4] != b"REDS":
        sys.exit(f"{sys.argv[1]} is not a script bundle.")

    strings, names, _, _, definitions, _ = find_tables(data)
    defs = [
        struct.unpack_from("<IIIIB", data, definitions[0] + 20 * i)
        for i in range(definitions[1])
    ]

    def name(index: int) -> str:
        at = strings[0] + struct.unpack_from("<I", data, names[0] + 4 * index)[0]
        return data[at : data.index(b"\0", at)].decode("latin-1")

    def full(index: int) -> str:
        own, parent = name(defs[index][0]), defs[index][1]
        return f"{full(parent)}::{own}" if 0 < parent < len(defs) else own

    functions = [i for i, d in enumerate(defs) if d[4] == FUNCTION]
    for wanted in sys.argv[2:]:
        targets = [i for i in functions if wanted in (name(defs[i][0]), full(i))]
        if not targets:
            print(f"{wanted}: no function has this full name")
        for target in targets:
            print(full(target))
            index = struct.pack("<I", target)
            for i in functions:
                start, size = defs[i][2], defs[i][3]
                if i != target and index in data[start : start + size]:
                    print("    called by", full(i))


if __name__ == "__main__":
    main()
