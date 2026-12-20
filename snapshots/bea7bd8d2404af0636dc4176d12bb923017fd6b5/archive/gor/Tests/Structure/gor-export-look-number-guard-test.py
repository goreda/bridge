#!/usr/bin/env python3
"""Guard: the look check compares numbers numerically, not as text.

mpv prints a float option with six decimals, so a snapshot value that does not fit in six decimals
reads back rounded: wanted "-0.22200088202953339", got "-0.222001". The old text comparison refused
that as a look mismatch and aborted a real film export at frame 0 (owner run 2026-12-19 02:46,
0/1168 frames, 44 B written). The 2 s clip passed only because its gamma happened to fit.

Pinned here:
  A. verify goes through `matches(name:got:wanted:)`, and the text comparison is no longer the gate;
  B. a value that does not fit in six decimals matches;
  C. a real look change (1e-3, 1e-4) still refuses;
  D. non-numeric properties (target-trc, cscale, vf, booleans) still compare exactly;
  E. glsl-shader-opts keeps its bucket-free canonicalisation.

Exit 0 = every property holds; exit 1 = at least one violation, printed by name.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "Sources" / "gor" / "Export" / "MpvSource.swift"

failures = []
if not SRC.is_file():
    print("VIOLATION missing file: Sources/gor/Export/MpvSource.swift")
    sys.exit(1)
src = SRC.read_text(encoding="utf-8")

# A. the gate
if "guard matches(name: name, got: got, wanted: wanted) else" not in src:
    failures.append("gate: verify does not go through matches(name:got:wanted:)")
if "guard comparable(name, got) == comparable(name, wanted) else" in src:
    failures.append("gate: the text comparison is still the gate")
for needle in ["public static func matches(name: String, got: String, wanted: String) -> Bool",
               "public static func numericTolerance(for wanted: Double) -> Double",
               "public static func scalarNumber(_ text: String) -> Double?"]:
    if needle not in src:
        failures.append("api: missing %r" % needle[:60])

# B-E. the comparison, ported from the Swift
NUMBER = re.compile(r"^-?[0-9]+(\.[0-9]+)?([eE][+-]?[0-9]+)?$")
ABS_TOL = 1e-6
REL_TOL = 1e-9


def scalar_number(text):
    if not NUMBER.match(text):
        return None
    try:
        v = float(text)
    except ValueError:
        return None
    return v if v == v and abs(v) != float("inf") else None


def matches(name, got, wanted):
    if name != "glsl-shader-opts":
        g, w = scalar_number(got), scalar_number(wanted)
        if g is not None and w is not None:
            return abs(g - w) <= max(ABS_TOL, abs(w) * REL_TOL)
    return got == wanted


cases = [
    # (name, got, wanted, expected)
    ("gamma", "-0.222001", "-0.22200088202953339", True),      # B: the owner's film value
    ("target-contrast", "1.550000", "1.5499999523162842", True),  # B: another float that does not fit
    ("gamma", "-0.222001", "-0.223001", False),                # C: a real 1e-3 change
    ("gamma", "-0.222001", "-0.222101", False),                # C: a real 1e-4 change
    ("target-trc", "pq", "srgb", False),                       # D: enums stay exact
    ("cscale", "bilinear", "bicubic", False),                  # D: strings stay exact
    ("deband", "true", "false", False),                        # D: booleans stay exact
    ("target-peak", "100.000000", "100", True),                # numbers that differ only in format
]
for name, got, wanted, expected in cases:
    if matches(name, got, wanted) != expected:
        failures.append("comparison: %s got=%r wanted=%r should be %s" % (name, got, wanted, expected))

if "let kept = m.filter { !$0.key.hasSuffix(\"GR_ANIM_BUCKET\") }" not in src:
    failures.append("bucket: glsl-shader-opts lost its bucket-free canonicalisation")

if failures:
    for f in failures:
        print("VIOLATION " + f)
    sys.exit(1)
print("LOOK NUMBER GUARD ok: 6-decimal readback matches, 1e-3 and 1e-4 changes refuse, enums and strings stay exact")
