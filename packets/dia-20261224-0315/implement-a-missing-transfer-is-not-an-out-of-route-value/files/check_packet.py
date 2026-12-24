#!/usr/bin/env python3
"""Claims over this card's own text. No product source and no product coordinate.

The coordinate check reads every file the card carries, not the SPEC alone and not the SPEC's front
half: a card whose SPEC is trimmed while the names stay in its checker, its claim fields and its
fixtures is the same failure with the evidence moved. Two files are excluded by name and the count of
files read is printed beside the verdict - this file, which spells the patterns it forbids, and
MANIFEST.tsv, whose digest column is hex by design.
"""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent
PKT = ROOT.parent
SPEC = (PKT / "SPEC.md").read_text(encoding="utf-8")
FIELDS = (ROOT / "claim-fields.txt").read_text(encoding="utf-8")
PINS = (ROOT / "pins.tsv").read_text(encoding="utf-8")

EXCLUDED = ("files/check_packet.py", "MANIFEST.tsv")
COORDS = re.compile(r"[\w./-]+\.(swift|js|mjs|ts)\b|Sources/|:\d{2,4}\b|\b[0-9a-f]{7,40}\b|\b\d{1,3}(,\d{3})+ bytes\b")
HEX = re.compile(r"\b[0-9a-f]{7,40}\b")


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


def pins_source_is_withheld():
    rows = [l for l in PINS.splitlines() if l.strip() and not l.startswith("source")]
    if not rows:
        return False, "pins.tsv carries no row"
    cells = rows[0].split("\t")
    if len(cells) < 2:
        return False, "pins.tsv row is not tab separated"
    source = cells[0]
    if HEX.search(source):
        return False, "pins.tsv names a commit"
    if "/" in source or ".swift" in source:
        return False, "pins.tsv names a repository or a file"
    if "private" not in source:
        return False, "pins.tsv does not say the base is withheld"
    return True, "the base column carries no repository, commit or file"


def main():
    read, hits = scan()
    pins_ok, pins_why = pins_source_is_withheld()
    checks = {
        "spec_uses_the_withheld_base_form": "Base: private unreproducible (no slice: the coordinates travel in the private assignment)" in SPEC,
        "no_product_coordinate_in_the_public_half": not hits,
        "claim_fields_are_listed": all(f in FIELDS for f in ("site", "public-surface", "name", "result")),
        "no_product_source_in_the_packet": not [p for p in PKT.rglob("*") if p.suffix in (".swift", ".js", ".mjs", ".ts")],
        "pins_carry_no_base": pins_ok,
    }
    for name in sorted(checks):
        detail = ""
        if not checks[name]:
            if name == "no_product_coordinate_in_the_public_half":
                detail = " " + " ".join(hits[:5])
            elif name == "pins_carry_no_base":
                detail = " " + pins_why
        print("%s %s%s" % (name, "PASS" if checks[name] else "FAIL", detail))
    print("COORD_SCAN files=%d excluded=%d hits=%d" % (read, len(EXCLUDED), len(hits)))
    return 0 if all(checks.values()) else 1


if __name__ == "__main__":
    raise SystemExit(main())
