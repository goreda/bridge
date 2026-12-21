#!/usr/bin/env python3
"""Three groups over one tree of TimingLedger.swift: what the card adds, and the two things it must keep.

Usage: python3 check.py <directory-containing-the-slice> [--arm]

--arm skips the pinned-bytes group so an arm's red is its own diagnosis.
"""
import hashlib, pathlib, re, sys

HERE = pathlib.Path(__file__).resolve().parent
NAME = "TimingLedger.swift"
ARM = "--arm" in sys.argv[1:]
fails = 0

def check(name, ok, detail=""):
    global fails
    print(("CHECK %s %s %s" % (name, "PASS" if ok else "FAIL", detail)).rstrip())
    if not ok: fails += 1

def rows(p):
    out = []
    for i, ln in enumerate(p.read_text(encoding="utf-8").split("\n")):
        if i == 0 or not ln.strip(): continue
        out.append(ln.split("\t"))
    return out

target = pathlib.Path(sys.argv[1]) / NAME
if not target.is_file():
    print("CHECK slice_present FAIL no %s" % NAME); sys.exit(2)
raw = target.read_bytes(); text = raw.decode("utf-8", "replace")

pin = rows(HERE / "pins.tsv")[0]
if ARM:
    print("CHECK the_slice_is_the_pinned_bytes SKIP arm mode")
else:
    check("the_slice_is_the_pinned_bytes",
          len(raw) == int(pin[3]) and hashlib.sha256(raw).hexdigest() == pin[4],
          "bytes=%d sha256=%s" % (len(raw), hashlib.sha256(raw).hexdigest()[:12]))

adds = [
    ("the_line_failure_has_its_own_receipt_field",
     "public private(set) var lastExportLineFailed = false" in text, "field declared"),
    ("the_field_is_reset_with_the_others",
     re.search(r"lastExportHeaderFailed = false\n\s*lastExportLineFailed = false", text) is not None, "reset block"),
    ("the_loop_names_a_line_failure_instead_of_a_silent_break",
     "let built = lineOverride?(e) ?? Self.exportLine(e, encoder: enc)" in text
     and "guard case .line(let l) = built else { stoppedOnLineFailure = true; break }" in text, "loop"),
    ("the_receipt_separates_the_two_causes",
     "if stoppedOnLineFailure { lastExportLineFailed = true } else { lastExportTruncated = true }" in text, "receipt branch"),
    ("the_line_builder_names_both_failures",
     "public enum ExportLineOutcome: Equatable" in text and "case encodeFailed" in text and "case utf8Failed" in text, "outcome type"),
]
bad = [n for n, ok, _ in adds if not ok]
check("every_added_property_holds", not bad, "adds=%d off=%d %s" % (len(adds), len(bad), bad))

keeps = [
    ("the_two_original_receipt_fields_are_still_declared_and_reset",
     "public private(set) var lastExportTruncated = false" in text
     and "public private(set) var lastExportHeaderFailed = false" in text
     and "        lastExportTruncated = false\n" in text, "fields and reset"),
    ("the_budget_subtraction_is_unchanged",
     "let budget = maxBytes - header.utf8.count - markerProbe.utf8.count" in text, "budget"),
    ("the_truncation_marker_is_still_appended",
     "if let marker = line(TruncationMarker(type: \"truncated\", omittedEvents: evs.count - written," in text, "marker"),
]
bad = [n for n, ok, _ in keeps if not ok]
check("every_preserved_property_holds", not bad, "keeps=%d off=%d %s" % (len(keeps), len(bad), bad))

print("CHECKS %s checks=3 fail=%d" % (HERE.name, fails))
sys.exit(1 if fails else 0)
