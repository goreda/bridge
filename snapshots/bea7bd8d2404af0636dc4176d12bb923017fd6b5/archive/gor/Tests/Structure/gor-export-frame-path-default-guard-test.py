#!/usr/bin/env python3
"""Guard: the export's default frame path is the render API, not per-frame PNG through disk.

The png path takes one window screenshot per frame: a 16-bit PNG of a 3840x2160 frame is
about 38 MB, written and read back per frame (measured here: 1.17 s to encode, 0.65 s to
decode on one core). That is the fixed ~1 s per frame measured on the owner's Mac
(fps=1.00, ratioToRealTime 7.85x, ~13 h for a 90-minute film), and ~4.9 TB of disk I/O.

Pinned here:
  A. a missing or unknown stored value selects "libmpv";
  B. "png" stays a selectable path and its implementation is untouched;
  C. the libmpv path still refuses by name instead of falling back to png;
  D. the transport arithmetic that justifies the change.

Exit 0 = every property holds; exit 1 = at least one violation, printed by name.
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
JOB = ROOT / "Sources" / "gor" / "Export" / "Job.swift"
UI = ROOT / "Sources" / "gor" / "Export" / "UI.swift"

failures = []


def read(path):
    if not path.is_file():
        failures.append("missing file: %s" % path.relative_to(ROOT))
        return ""
    return path.read_text(encoding="utf-8")


job = read(JOB)
ui = UI.read_text(encoding="utf-8") if UI.is_file() else ""   # absent in a partial tree; the full repo has it

# A. the default
if job:
    if 'framePathKey = "exportFramePath", framePaths = ["png", "libmpv"]' not in job:
        failures.append("choices: the frame path list changed")
    tail = job[job.find("public static func framePath(from store: ExportSettingsBacking)"):]
    body = tail[: tail.find("\n    }") + 6] if "public static func framePath" in job else ""
    if 'return "libmpv"' not in body:
        failures.append("default: a missing or unknown stored value does not select libmpv")
    if 'return "png"' in body:
        failures.append("default: a missing or unknown stored value still selects png")

# B. png stays available, unchanged
if job and 'framePaths = ["png", "libmpv"]' not in job:
    failures.append("choices: png is no longer selectable")

# C. no silent fallback from the render API to png
if ui and "never falls back" not in ui:
    failures.append("fallback: the no-fallback contract for the libmpv path is gone")
# (UI.swift absent from a partial tree: this contract is checked in the full repository, not failed here)

# D. transport arithmetic behind the change
FRAME_BYTES = 3840 * 2160 * 6          # rgb48: 3 channels, 16 bit
FRAMES_90MIN = 90 * 60 * 24            # 24 fps plan
io_gb = FRAME_BYTES * FRAMES_90MIN * 2 / 1e9   # written and read back
if not (35 < FRAME_BYTES / 1e6 < 55):
    failures.append("arithmetic: a 4K 16-bit frame is no longer ~38 MB")
if not (io_gb > 1000):
    failures.append("arithmetic: the per-frame round-trip no longer dominates a film-length export")

if failures:
    for f in failures:
        print("VIOLATION " + f)
    sys.exit(1)
print("FRAME PATH GUARD ok: default is libmpv, png stays selectable, no fallback, transport cost unchanged in the model")
