#!/usr/bin/env python3
"""Guard: the export reports its per-frame time as disjoint stages, from the run's own numbers.

The owner's order (2026-12-19): four numbers per frame before any optimisation proposal, because four
proposals in one night were guesses about which term dominated. The stages are
frame-step, render, readback, decode, encode, plus the encode's own split (sws, mux) from the bridge.

Pinned here, by name:
  A. the bridge times the CPU colour conversion and the container write and drains them;
  B. the render thread times glReadPixels and the source forwards it;
  C. the frame loop reports render and readback as disjoint numbers (readback taken out of the source's
     combined screenshot column, so the stages add up);
  D. the app emits the bridge's stage row.

Exit 0 = every property holds; exit 1 = at least one violation, printed by name.
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
C = ROOT / "Sources" / "gorencode" / "gor_export.c"
H = ROOT / "Sources" / "gorencode" / "include" / "gor_export.h"
ENC = ROOT / "Sources" / "gor" / "Export" / "Encoding.swift"
LIB = ROOT / "Sources" / "gor" / "Export" / "LibmpvSource.swift"
MPV = ROOT / "Sources" / "gor" / "Export" / "MpvSource.swift"
UI = ROOT / "Sources" / "gor" / "Export" / "UI.swift"

failures = []

# guard-red-rule-test reads this as data: each edit must turn this guard RED.
MUTATIONS = [
    {"why": "the container write stops being timed",
     "file": "Sources/gorencode/gor_export.c",
     "find": "  cost_add(0.0, (double)(av_gettime_relative() - wt0) / 1000.0, 0);", "replace": ""},
    {"why": "readback is no longer taken out of the screenshot column (the stages stop adding up)",
     "file": "Sources/gor/Export/MpvSource.swift",
     "find": "let renderRaw = c.shot / n - rbPer", "replace": "let renderRaw = c.shot / n"},
]

def check(name, ok, detail=""):
    if not ok:
        failures.append(name + ((": " + detail) if detail else ""))

texts = {}
for p in (C, H, ENC, LIB, MPV, UI):
    if not p.is_file():
        failures.append("missing file: " + str(p.relative_to(ROOT)))
    else:
        texts[p] = p.read_text(errors="replace")

if texts:
    c = texts.get(C, ""); h = texts.get(H, ""); enc = texts.get(ENC, "")
    lib = texts.get(LIB, ""); mpv = texts.get(MPV, ""); ui = texts.get(UI, "")
    check("A: the bridge has one cost accumulator", "static void cost_add(double sws_ms, double mux_ms, int64_t frames)" in c)
    check("A: the CPU colour conversion is timed", "cost_add((double)(av_gettime_relative() - ct0) / 1000.0, 0.0, 1);" in c)
    check("A: the container write is timed", "cost_add(0.0, (double)(av_gettime_relative() - wt0) / 1000.0, 0);" in c)
    check("A: the drain resets the window", "int gor_export_stage_cost(double *sws_ms, double *mux_ms, int64_t *frames)" in c
          and "g_cost_sws_ms = 0; g_cost_mux_ms = 0; g_cost_frames = 0;" in c)
    check("A: the header declares the drain", "gor_export_stage_cost(double *sws_ms, double *mux_ms, int64_t *frames);" in h)
    check("A: Swift drains it only where the bridge exists", "public static func drainStageCost()" in enc and "static func drainStageCost()" in enc)
    check("B: the render thread times the readback", "readbackMs += rbMs; readbackFrames += 1" in lib)
    check("B: the source forwards it", "currentRenderer()?.takeReadbackCost()" in lib)
    check("B: the protocol asks for it with a default", "func takeReadbackCost() -> (ms: Double, frames: Int)?" in mpv
          and "func takeReadbackCost() -> (ms: Double, frames: Int)? { nil }" in mpv)
    check("C: the row reports disjoint stages", "frame-step=%.1f render=%.1f readback=%.1f decode=%.1f encode=%.1f" in mpv)
    # Both frame-loop sites subtract the readback; "present somewhere" let one of them drift while the
    # guard stayed green (measured: the delivered MUTATIONS entry edits one of the two and the guard
    # did not move). The count is the pin.
    disjoint_sites = mpv.count("let renderRaw = c.shot / n - rbPer")
    check("C: readback is taken out of the combined column at both sites", disjoint_sites == 2,
          "found %d of 2" % disjoint_sites)
    clamp_sites = mpv.count("let clampMark = renderRaw < 0 ?")
    check("C: a clamped render keeps its raw figure in the row", clamp_sites == 2 and "render-clamped=%.1f" in mpv,
          "clamp markers %d of 2" % clamp_sites)
    check("D: the app emits the bridge stage row", 'diagRow("encoder-cost"' in ui)

def run_mutations():
    """Apply each MUTATIONS entry to the tree and require this guard to go red. Restores either way."""
    import shutil
    import subprocess
    import tempfile
    ok = True
    for m in MUTATIONS:
        target = ROOT / m["file"]
        if not target.is_file() or m["find"] not in target.read_text():
            print("SELF-TEST FAIL %s: the edit does not apply" % m["why"])
            ok = False
            continue
        backup = Path(tempfile.mkdtemp()) / target.name
        shutil.copy2(target, backup)
        try:
            target.write_text(target.read_text().replace(m["find"], m["replace"], 1))
            r = subprocess.run([sys.executable, __file__], capture_output=True, text=True)
            caught = r.returncode != 0
            print("%s %s" % ("SELF-TEST PASS" if caught else "SELF-TEST FAIL", m["why"]))
            ok = ok and caught
        finally:
            shutil.copy2(backup, target)
    return ok


if "--self-test" in sys.argv:
    # Without a consumer the list above was data nobody executed ("mutation-tested" as a claim).
    sys.exit(0 if run_mutations() and not failures else 1)

if failures:
    for f in failures:
        print("VIOLATION " + f)
    sys.exit(1)
print("EXPORT STAGE COST GUARD ok: stages timed, disjoint and reported")
