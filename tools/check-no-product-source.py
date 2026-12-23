#!/usr/bin/env python3
"""Rule 190: a card packet does not carry a product source file.

The owner's rule is that product source stays off the bridge in any form. A card names the file and the line and
the reader opens the base commit in its own clone; the bytes never travel. The desk's own harness (check.py,
mutate.py, the witness) is not product source and is not what this refuses.

Refused: anything under a packet's files/Sources/ tree, and any file with a product-source extension
(.mjs .js .ts .lua .c .h .rs) anywhere under packets/. A .swift or .py file is refused unless its name is one the
desk writes for itself (check.py, mutate.py, arm-gate.py, check_*.py, witness-*.swift).

Usage: check-no-product-source.py [packet dir ...]   (default: all of packets/)
"""
import os
import pathlib
import re
import sys

ROOT = pathlib.Path(os.environ.get("CUT_ROOT") or pathlib.Path(__file__).resolve().parent.parent)
SOURCE_EXT = {".mjs", ".js", ".ts", ".tsx", ".lua", ".c", ".h", ".rs"}
GUARDED = {".swift", ".py"}
HARNESS = re.compile(r"^(check\.py|mutate\.py|arm-gate\.py|check_[a-z0-9_]+\.py|mutate_[a-z0-9_]+\.py|witness-[a-z0-9_-]+\.swift)$")
BASELINE = ROOT / "tools/no-product-source-baseline.txt"


def baseline():
    if not BASELINE.exists():
        return set()
    return {l.split("\t")[0].strip() for l in BASELINE.read_text(encoding="utf-8").split("\n") if l.strip() and not l.startswith("#")}


def main(argv):
    # An argument this gate does not understand is refused, never interpreted (rule 17, main 2026-12-23 13:09):
    # this gate has no flags, so a -- argument is a caller's mistake and reading it as a path either fails with
    # a confusing message or, worse, scans a directory that does not exist and reports clean.
    _bad = [a for a in argv if a.startswith("--")]
    if _bad:
        print("BAD_ARG %s: this gate takes no flags and does not understand %s, so it did not run"
              % (__file__.rsplit("/", 1)[-1], ", ".join(_bad)))
        sys.exit(2)
    dirs = [pathlib.Path(a) for a in argv] or [pathlib.Path("packets")]
    # A directory that is not there is not an empty one: the flag half of this defect was refused above, and this
    # is the other half. Scanning a path that does not exist read zero files and printed a clean line, which is
    # green about nothing whether the path was a typo or a misconfiguration (main, 2026-12-23 13:11).
    missing = [str(d) for d in dirs if not (ROOT / d).is_dir()]
    if missing:
        print("NO_PRODUCT_SOURCE_NO_DIR %s: not a directory, so this gate read nothing"
              % ", ".join(missing))
        return 1
    frozen = baseline()
    bad = checked = 0
    for d in dirs:
        for f in sorted((ROOT / d).rglob("*")):
            if not f.is_file():
                continue
            rel = str(f.relative_to(ROOT))
            checked += 1
            parts = rel.split("/")
            in_sources = "files" in parts and "Sources" in parts
            ext = f.suffix.lower()
            if in_sources or ext in SOURCE_EXT or (ext in GUARDED and not HARNESS.match(f.name)):
                if rel in frozen:
                    continue
                print(f"PRODUCT_SOURCE {rel}")
                bad += 1
    # A scan that read nothing has not passed. The same rule the Lua step holds (a skip is not a pass) and the
    # same shape as every acceptance line on this bridge: a check that did not look at anything has not passed.
    if checked == 0:
        print("NO_PRODUCT_SOURCE_EMPTY %s: 0 files under the paths it was given, so it looked at nothing and has "
              "not passed" % ", ".join(str(d) for d in dirs))
        return 1
    print(f"no_product_source files={checked} violations={bad} baselined={len(frozen)}")
    print("NO_PRODUCT_SOURCE_RED" if bad else "NO_PRODUCT_SOURCE_OK")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
