#!/usr/bin/env python3
"""Three groups over one tree of EmbeddedCuePacket.swift: what the card adds, and the two things it must keep.

Usage: python3 check.py <directory-containing-the-slice> [--arm]
"""
import hashlib, pathlib, re, sys

HERE = pathlib.Path(__file__).resolve().parent
NAME = "EmbeddedCuePacket.swift"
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
    ("the_refusal_type_exists", "public enum ASSRefusal: Equatable, Sendable" in text, "enum"),
    ("the_four_payload_refusals_are_named",
     all(c in text for c in ("case noEventsFormat", "case textColumnNotLastOrRepeated",
                             "case multiLinePayload", "case fieldCountMismatch")), "cases"),
    ("parse_answers_a_result",
     "private func parseASS(_ payload: String) -> Result<[SubtitleCue], ASSRefusal>" in text, "signature"),
    ("every_refusal_site_names_its_case", text.count("return .failure(.") == 5, "sites=%d" % text.count("return .failure(.")),
    ("the_caller_can_read_the_refusal",
     "public func assRefusal(payload: Data) -> ASSRefusal?" in text, "accessor"),
]
bad = [n for n, ok, _ in adds if not ok]
check("every_added_property_holds", not bad, "adds=%d off=%d %s" % (len(adds), len(bad), bad))

keeps = [
    ("the_public_entry_point_keeps_its_signature",
     "public func cues(payload: Data, pts: Double, duration: Double) -> [CueOutputEvent]" in text, "signature"),
    ("a_refusal_still_answers_an_empty_list",
     "guard let parsed = parse(text) else { return [] }" in text, "entry point"),
    ("the_header_and_field_rules_are_unchanged",
     'if inEvents && l.lowercased().hasPrefix("format:")' in text and "private static func eventsFormatFields" in text, "header"),
    ("the_compact_text_helper_is_unchanged",
     "private func compactText(_ s: String) -> String?" in text, "helper"),
]
bad = [n for n, ok, _ in keeps if not ok]
check("every_preserved_property_holds", not bad, "keeps=%d off=%d %s" % (len(keeps), len(bad), bad))

print("CHECKS %s checks=3 fail=%d" % (HERE.name, fails))
sys.exit(1 if fails else 0)
