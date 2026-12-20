#!/usr/bin/env python3
"""Guard: the export's percent and ETA come from one weighted model, so the tail counts.

The old counter took frames handed to the encoder, capped at 99, and derived the ETA from the
frame rate alone. In the owner's 02:41 run that meant 25.8 s sitting at 99% while x265 drained
its lookahead (75% of the output bytes were written after the last frame), the muxer closed and
the file check decoded the output.

Pinned here:
  A. the model exists with the reading it must offer, and the tail estimate is measured and stored;
  B. the UI uses the model and no longer counts frames alone;
  C. only a published terminal teaches the next run;
  D. the arithmetic, ported line for line from the Swift model, on the owner's measured numbers.

Exit 0 = every property holds; exit 1 = at least one violation, printed by name.
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MODEL = ROOT / "Sources" / "gor" / "Export" / "ExportProgressModel.swift"
UI = ROOT / "Sources" / "gor" / "Export" / "UI.swift"

failures = []


def text(path, name):
    if not path.is_file():
        failures.append("missing file: %s" % name)
        return ""
    return path.read_text(encoding="utf-8")


model = text(MODEL, "Sources/gor/Export/ExportProgressModel.swift")
ui = text(UI, "Sources/gor/Export/UI.swift")

# A. the model
for needle in ["public func reading(framesHandedOver: Int64, secondsPerFrame: Double, tailElapsed: Double) -> Reading",
               "public static func tailEstimate(framesSeconds: Double, defaultSeconds: Double = 5) -> Double",
               "public static func storeTailSeconds(_ seconds: Double)",
               "inTail && tailElapsed > tail.seconds ? nil"]:
    if model and needle not in model:
        failures.append("model: missing %r" % needle[:60])

# B. the UI uses it and dropped the frame-only counter
if ui:
    if "ExportProgressModel(plannedFrames:" not in ui:
        failures.append("ui: the progress row does not use the weighted model")
    if "min(99, Int(99 * s.framesWritten" in ui:
        failures.append("ui: the frame-only percent is still there")
    if "reading.etaSeconds" not in ui:
        failures.append("ui: the ETA is not the model's")
    # C. only a published terminal stores the estimate
    if "if case .finished(.published(_, _)) = terminal { ExportProgressModel.storeTailSeconds(tail)" not in ui:
        failures.append("ui: the tail is not stored from a published terminal")

# D. arithmetic, ported from the Swift reading()
def reading(planned, handed, per_frame, tail_seconds, tail_elapsed):
    if planned <= 0:
        return 0.0, None, False
    tail_frames = tail_seconds / per_frame if per_frame > 0 else 0
    total = planned + tail_frames
    h = min(max(0, handed), planned)
    in_tail = handed >= planned
    done = h + (min(tail_frames, max(0, tail_elapsed) / per_frame) if (in_tail and per_frame > 0) else 0)
    pct = min(100, max(0, 100 * done / total)) if total > 0 else 0
    eta = None if (in_tail and tail_elapsed > tail_seconds) else (max(0, total - done) * per_frame if per_frame > 0 else None)
    return pct, eta, in_tail

planned = 48
per_frame = 15.10 / 48          # the owner's frames phase: 48 frames in 15.10 s
tail = 25.8                     # the measured tail
p_hand, e_hand, t_hand = reading(planned, planned, per_frame, tail, 0.0)
p_mid, _, _ = reading(planned, planned, per_frame, tail, tail / 2)
p_end, _, _ = reading(planned, planned, per_frame, tail, tail)
p_over, e_over, _ = reading(planned, planned, per_frame, tail, tail + 5)

if not (p_hand < 50):
    failures.append("arithmetic: at handover the percent still jumps near the top (%.1f%%)" % p_hand)
if not (p_hand < p_mid < p_end):
    failures.append("arithmetic: the percent does not advance through the tail (%.1f, %.1f, %.1f)" % (p_hand, p_mid, p_end))
if abs(p_end - 100) > 0.001:
    failures.append("arithmetic: the model does not reach 100 when every share is spent")
if e_hand is None or not (20 < e_hand < 35):
    failures.append("arithmetic: the ETA at handover does not show the tail (got %r)" % (e_hand,))
if e_over is not None:
    failures.append("arithmetic: an overrun tail reports a number instead of unknown")
old_percent = min(99, 99 * planned // planned)
if old_percent != 99:
    failures.append("arithmetic: the old counter no longer reproduces the 99% plateau")

if failures:
    for f in failures:
        print("VIOLATION " + f)
    sys.exit(1)
print("PROGRESS MODEL GUARD ok: tail counted, percent %.0f%% at handover -> %.0f%% mid-tail -> 100%%, ETA %.0f s at handover, overrun = unknown"
      % (p_hand, p_mid, e_hand))
