#!/usr/bin/env python3
"""Claims over this card's own text. No Swift, no product source, no product tree."""
import pathlib, re

ROOT = pathlib.Path(__file__).resolve().parent
PKT = ROOT.parent
SPEC = (PKT / "SPEC.md").read_text(encoding="utf-8")
FIELDS = (ROOT / "claim-fields.txt").read_text(encoding="utf-8")
ANCH = (ROOT / "anchors.tsv").read_text(encoding="utf-8")

def main():
    rows = [ln for ln in ANCH.split("\n")[1:] if ln.strip()]
    anchors = [int(ln.split("\t")[0]) for ln in rows]
    checks = {
        "spec_names_the_base": re.search(r"^Base: gorav [0-9a-f]{7,40}$", SPEC, re.M) is not None,
        "spec_names_the_file_and_its_size": "Sources/GorAVSubtitles/ASSParser.swift" in SPEC and "25,321 bytes" in SPEC,
        "anchors_stay_inside_the_file": bool(anchors) and max(anchors) <= 499 and min(anchors) >= 1,
        "claim_fields_are_listed": all(f in FIELDS for f in ("line_written", "answer", "conflated_with", "nil_count", "callers_can_tell")),
        "no_product_source_in_the_packet": not [p for p in PKT.rglob("*") if p.suffix in (".swift", ".js", ".mjs", ".ts")],
    }
    for name in sorted(checks):
        print("%s %s" % (name, "PASS" if checks[name] else "FAIL"))
    return 0 if all(checks.values()) else 1

if __name__ == "__main__":
    raise SystemExit(main())
