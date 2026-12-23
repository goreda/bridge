#!/usr/bin/env python3
"""Claims over this card's own text. No Swift, no product source, no product coordinates.

The coordinate check reads every file the card carries, not the SPEC alone and not the SPEC's
front half: the 2026-12-23 lesson was a card whose SPEC was trimmed while the names stayed in the
checker, the claim fields and the fixtures beside it, and this gate stayed green through three
returns. Two files are excluded by name and the count of files read is printed beside the verdict -
files/check.py, which spells the patterns it forbids, and MANIFEST.tsv, whose digest column is hex
by design. A coordinate anywhere else is a hit, and a hit prints its path, line and token.
"""
import pathlib, re

ROOT = pathlib.Path(__file__).resolve().parent
PKT = ROOT.parent
SPEC = (PKT / "SPEC.md").read_text(encoding="utf-8")
FIELDS = (ROOT / "claim-fields.txt").read_text(encoding="utf-8")

EXCLUDED = ("files/check.py", "MANIFEST.tsv")
COORDS = re.compile(r"[\w./-]+\.(swift|js|mjs|ts)\b|Sources/|:\d{2,4}\b|\b[0-9a-f]{7,40}\b|\b\d{1,3}(,\d{3})+ bytes\b")


def scan():
    read, hits = 0, []
    for p in sorted(PKT.rglob("*")):
        if not p.is_file():
            continue
        rel = p.relative_to(PKT).as_posix()
        if rel in EXCLUDED:
            continue
        read += 1
        text = p.read_text(encoding="utf-8", errors="replace")
        for n, line in enumerate(text.splitlines(), 1):
            for m in COORDS.finditer(line):
                hits.append("%s:%d:%s" % (rel, n, m.group(0)))
    return read, hits


def main():
    read, hits = scan()
    checks = {
        "spec_uses_the_withheld_base_form": "Base: private unreproducible (no slice: the inputs travel in the private assignment)" in SPEC,
        "no_product_coordinate_in_the_public_half": not hits,
        "claim_fields_are_listed": all(f in FIELDS for f in ("input_written", "answer", "collapsed_with", "empty_count", "callers_can_tell")),
        "no_product_source_in_the_packet": not [p for p in PKT.rglob("*") if p.suffix in (".swift", ".js", ".mjs", ".ts")],
    }
    for name in sorted(checks):
        verdict = "PASS" if checks[name] else "FAIL"
        detail = ""
        if name == "no_product_coordinate_in_the_public_half" and hits:
            detail = " " + " ".join(hits[:5])
        print("%s %s%s" % (name, verdict, detail))
    print("COORD_SCAN files=%d excluded=%d hits=%d" % (read, len(EXCLUDED), len(hits)))
    return 0 if all(checks.values()) else 1


if __name__ == "__main__":
    raise SystemExit(main())
