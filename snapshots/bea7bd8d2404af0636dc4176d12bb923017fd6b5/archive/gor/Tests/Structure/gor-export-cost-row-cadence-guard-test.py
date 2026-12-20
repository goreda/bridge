#!/usr/bin/env python3
"""Guard: every export run reports where its time went, including runs shorter than a cadence.

The 02:41 run was 48 frames. The cost row was emitted every 100 frames, so it printed nothing and
the 25.8 s tail could not be attributed from the log. A row every 25 frames plus one final row makes
every run measurable, at no cost to the picture.

Pinned: the cadence is 25, the final row exists on the normal path, and the row still names the four
stages the split needs.
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "Sources" / "gor" / "Export" / "MpvSource.swift"

failures = []
if not SRC.is_file():
    print("VIOLATION missing file: Sources/gor/Export/MpvSource.swift")
    sys.exit(1)
src = SRC.read_text(encoding="utf-8")

if "if delivered % 25 == 0" not in src:
    failures.append("cadence: the cost row is not emitted every 25 frames")
if "if delivered % 100 == 0" in src:
    failures.append("cadence: the old 100-frame cadence is still there")
if 'final%d ms/frame' not in src:
    failures.append("final row: no cost row at the end of a run")
for stage in ["frame-step=%.1f", "screenshot=%.1f", "decode=%.1f", "encode=%.1f"]:
    if stage not in src:
        failures.append("stages: the row no longer names %s" % stage)

if failures:
    for f in failures:
        print("VIOLATION " + f)
    sys.exit(1)
print("COST ROW GUARD ok: 25-frame cadence plus a final row, four stages named")
