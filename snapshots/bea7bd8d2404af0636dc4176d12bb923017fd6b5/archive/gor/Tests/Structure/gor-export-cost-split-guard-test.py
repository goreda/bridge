#!/usr/bin/env python3
"""Guard: the frame cost row splits the encoder column into conversion and encoder call, and the
encoder-cost row keeps printing from the same window.

The C bridge (Sources/gorencode/gor_export.c, gor_export_stage_cost) times the sws conversion apart
from the encoder, and drains on read. One drainer only:

  A. the frame loop drains once per cost row (cadence and final) and publishes the window;
  B. the split row prints only when the published window covers the row's own frame count;
  C. encode-call is the encode column minus the conversion, never a second reading;
  D. an uncovered window keeps the old row and marks the stage frame count;
  E. the encoder-cost row in UI reads the published window and never drains;
  F. with no published window the encoder-cost row still prints, marked stage-frames=none;
  G. exactly two drain call sites in Export/, both in the frame loop.

Exit 0 = every property holds; exit 1 = at least one violation, printed by name.
Run with --self-test to prove each mutation turns this guard red.
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "Sources" / "gor" / "Export"
MPV = SRC / "MpvSource.swift"
UI = SRC / "UI.swift"
ENC = SRC / "Encoding.swift"

failures = []


def fail(name, detail=""):
    failures.append(name if not detail else "%s: %s" % (name, detail))


def check(mpv, ui, enc):
    """Every property, on the two texts. Returns the list of failure names."""
    out = []

    def need(name, cond, detail=""):
        if not cond:
            out.append(name if not detail else "%s: %s" % (name, detail))

    # A. one drain per row, and each drained window is published
    need("drain count", mpv.count("ExportRunConstruction.drainStageCost()") == 2,
         "found %d" % mpv.count("ExportRunConstruction.drainStageCost()"))
    need("publish count", mpv.count("ExportStageCostSnapshot.publish(.init(swsMs: s.swsMs, muxMs: s.muxMs, frames: s.frames))") == 2,
         "found %d" % mpv.count("ExportStageCostSnapshot.publish("))
    need("snapshot type", "public enum ExportStageCostSnapshot" in enc and "public static func last() -> Window?" in enc)
    need("snapshot home", "public enum ExportStageCostSnapshot" not in mpv,
         "the type must live in Encoding.swift next to drainStageCost, not in the frame loop's file")

    # B. the split is gated on the window covering this row's frames
    need("coverage gate", mpv.count("let stageCovers = stage.map { $0.frames > 0 && Int64($0.frames) == Int64(c.frames) } ?? false") == 2)
    need("coverage used", mpv.count("if let s = stage, stageCovers {") == 2)

    # C. encode-call is the remainder
    need("remainder", mpv.count("encodeMs / n - convPer") == 2)

    # D. the fallback keeps the old row and marks an uncovered window
    need("fallback row", mpv.count("decode=%.1f encode=%.1f%@%@") == 2)
    need("fallback mark", mpv.count(" stage-frames=%lld") == 2)

    # split columns, twice each
    for token in ("convert=%.1f", "encode-call=%.1f", "mux=%.1f"):
        need("column %s" % token, mpv.count(token) == 2, "found %d" % mpv.count(token))

    # E. the encoder-cost row reads the snapshot and never drains
    need("ui reads snapshot", "if let w = ExportStageCostSnapshot.last(), w.frames > 0 {" in ui)
    need("ui no drain", "drainStageCost" not in ui)
    need("ui sws column", 'ms/frame: sws=%.1f mux=%.1f", stage, w.frames, w.swsMs / n, w.muxMs / n' in ui)

    # F. no window: the row still prints and says so
    need("ui empty marker", "stage-frames=none" in ui and 'diagRow("encoder-cost"' in ui)

    # G. two drain sites in the module, both in the frame loop
    sites = mpv.count("ExportRunConstruction.drainStageCost()") + ui.count("ExportRunConstruction.drainStageCost()")
    need("drain sites", sites == 2, "found %d" % sites)
    return out


def main():
    mpv = MPV.read_text(encoding="utf-8")
    ui = UI.read_text(encoding="utf-8") if UI.is_file() else ""
    enc = ENC.read_text(encoding="utf-8") if ENC.is_file() else ""

    for name in check(mpv, ui, enc):
        fail(name)

    if "--self-test" in sys.argv:
        mutations = [
            ("publish count", mpv.replace("ExportStageCostSnapshot.publish(.init(swsMs: s.swsMs, muxMs: s.muxMs, frames: s.frames))", "()", 1), ui),
            ("remainder", mpv.replace("encodeMs / n - convPer", "encodeMs / n"), ui),
            ("coverage gate", mpv.replace("let stageCovers = stage.map { $0.frames > 0 && Int64($0.frames) == Int64(c.frames) } ?? false", "let stageCovers = true", 1), ui),
            ("column convert=%.1f", mpv.replace("convert=%.1f ", "sws=%.1f ", 1), ui),
            ("fallback mark", mpv.replace(" stage-frames=%lld", "", 1), ui),
            ("ui no drain", mpv, ui.replace("if let w = ExportStageCostSnapshot.last(), w.frames > 0 {", "if let w = ExportRunConstruction.drainStageCost(), w.frames > 0 {", 1)),
            ("ui empty marker", mpv, ui.replace("stage-frames=none", "no window", 1)),
        ]
        for expected, m, u in mutations:
            if (m, u) == (mpv, ui):
                fail("self-test mutation applied", expected)
                continue
            got = check(m, u, enc)
            if not any(g == expected or g.startswith(expected + ":") for g in got):
                fail("self-test mutation caught", "%s -> %s" % (expected, got))

    if failures:
        for f in failures:
            print("VIOLATION " + f)
        return 1
    print("COST SPLIT GUARD ok: one drain per row, window published, encode-call is the remainder, "
          "uncovered windows keep the old row, encoder-cost row reads the window and marks an empty one")
    return 0


if __name__ == "__main__":
    sys.exit(main())
