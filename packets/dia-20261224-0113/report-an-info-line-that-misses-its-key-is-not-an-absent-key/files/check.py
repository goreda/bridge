#!/usr/bin/env python3
"""Claims over this card's own text. No Swift, no product source, no product coordinates."""
import pathlib, re

ROOT = pathlib.Path(__file__).resolve().parent
PKT = ROOT.parent
SPEC = (PKT / "SPEC.md").read_text(encoding="utf-8")
FIELDS = (ROOT / "claim-fields.txt").read_text(encoding="utf-8")

COORDS = re.compile(r"[\w./-]+\.(swift|js|mjs|ts)\b|Sources/|:\d{2,4}\b|\b[0-9a-f]{7,40}\b|\b\d{1,3}(,\d{3})+ bytes\b")

def main():
    checks = {
        "spec_uses_the_withheld_base_form": "Base: private unreproducible (no slice: the inputs travel in the private assignment)" in SPEC,
        "spec_states_no_product_coordinate": not COORDS.search(SPEC.split("Refusals:")[0].replace("Base: private unreproducible", "")),
        "claim_fields_are_listed": all(f in FIELDS for f in ("input_written", "answer", "collapsed_with", "empty_count", "callers_can_tell")),
        "no_product_source_in_the_packet": not [p for p in PKT.rglob("*") if p.suffix in (".swift", ".js", ".mjs", ".ts")],
    }
    for name in sorted(checks):
        print("%s %s" % (name, "PASS" if checks[name] else "FAIL"))
    return 0 if all(checks.values()) else 1

if __name__ == "__main__":
    raise SystemExit(main())
