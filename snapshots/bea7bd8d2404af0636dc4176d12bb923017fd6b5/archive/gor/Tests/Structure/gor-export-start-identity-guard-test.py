#!/usr/bin/env python3
"""Guard: the start fence's local-file identity leg, and the refusals that must survive it.

The shipped tree refuses every local-file export because the start fence requires an
opened-file receipt that the mpv backend has never had. The restoration lets the fence and
the in-run comparison accept the identity the capture took at Start build from a descriptor
the app opened, while every other refusal stays exactly where it was.

Pinned here:
  A. the fence takes a capture identity and uses it only when the backend has no receipt;
  B. the in-run comparison accepts the same value;
  C. the refusals that must remain, each by name:
     - device/inode/bytes/mtime disagreement -> mediaChangedDuringCapture
     - no identity at all                    -> invalidSource
     - plan-vs-now recheck before commit     -> recheckBeforeCommit still compares bytes/mtime
     - feed opened on another file           -> feedSourceMismatch
     - route/pixel/colour admission          -> ExportOpenGuard.check still runs

Exit 0 = every property holds; exit 1 = at least one violation, printed by name.
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "Sources" / "gor"
UI = SRC / "Export" / "UI.swift"
ENC = SRC / "Export" / "Encoding.swift"

failures = []


def read(path):
    if not path.is_file():
        failures.append("missing file: %s" % path.relative_to(ROOT))
        return ""
    return path.read_text(encoding="utf-8")


ui = read(UI)
enc = read(ENC)

# A. fence signature + receipt-first order
if ui:
    if "captureIdentity: ExportFileIdentity? = nil" not in ui:
        failures.append("fence: no captureIdentity parameter")
    if "let receipt = adapter.playingSourceIdentity()" not in ui:
        failures.append("fence: the backend receipt is not read first")
    if "guard let playing = receipt ?? captureIdentity else" not in ui:
        failures.append("fence: the capture identity is not the fallback behind the receipt")

# B. in-run comparison
if enc:
    if "captureIdentity: result.capture?.sourceIdentity" not in enc:
        failures.append("in-run: the fence is not given the capture identity")
    if "adapter.playingSourceIdentity() ?? result.capture?.sourceIdentity" not in enc:
        failures.append("in-run: the comparison does not accept the capture identity")

# C. the refusals that must remain, by name
if ui:
    fence_at = ui.find("public static func startFence")
    # The whole tail from the fence on, not a fixed window: a 3000-character slice made this guard fail when a
    # later patch added lines above the refusal, which is a guard artefact and not a lost refusal.
    fence = ui[fence_at:] if fence_at >= 0 else ""
    if "playing.device == planned.device, playing.inode == planned.inode, playing.bytes == job.source.bytes, playing.mtimeNs == job.source.mtimeNs" not in fence:
        failures.append("refusal lost: the device/inode/bytes/mtime comparison in the fence")
    if "return .mediaChangedDuringCapture" not in fence:
        failures.append("refusal lost: mediaChangedDuringCapture in the fence")
    if "return .invalidSource(" not in fence:
        failures.append("refusal lost: invalidSource when no identity exists")
    if "neither the playing player's opened file nor the capture's Start-build identity was recorded" not in fence:
        failures.append("refusal lost: the no-identity sentence that names both legs")
    if "the playing player's opened file is not recorded and no capture identity was passed" not in fence:
        failures.append("refusal lost: the sentence for the leg that is actually missing")

if enc:
    if "ExportAsSeenPreflight.recheckBeforeCommit(job: job, adapter: adapter)" not in enc:
        failures.append("refusal lost: recheckBeforeCommit before commit")
    if "return .failure(.feedSourceMismatch)" not in enc:
        failures.append("refusal lost: feedSourceMismatch")
    if "ExportOpenGuard.check(expect:" not in enc:
        failures.append("refusal lost: ExportOpenGuard.check")

if failures:
    for f in failures:
        print("VIOLATION " + f)
    sys.exit(1)
print("START IDENTITY GUARD ok: capture identity accepted behind the backend receipt; every other refusal still in place")
