#!/usr/bin/env python3
"""Guard: the encode runs on a depth-1 lane, so frame n's encode overlaps frame n+1's render, and the cost row
still reports the encoder's real time.

Owner order 2026-12-19 16:13 (FIFO depth 1). The change is only safe if the measurement moves with it: once the
producer stops waiting for the encode, the old "encode" column would fall to the handoff time and lie.

Pinned here:
  A. ExportEncodeLane exists with a depth of one (a single-slot semaphore), and submit waits on that slot;
  B. finish drains the slot before it returns, so the backend is finished after the last encode;
  C. the first encoder error is stored and rethrown to the producer, never swallowed;
  D. the rgba64 route submits to the lane and no longer calls encodeRGBA64 inline;
  E. the lane publishes cumulative totals and the cost row reads them, printing encode (lane), encode-call
     (lane minus conversion) and handoff (what the producer waited);
  F. the row marks a window where the lane has not finished every frame yet.

The stub model at the bottom is a MODEL built from the owner's own cost row, not a measurement: it says what the
depth-1 schedule should do with those numbers, so the Mac run has something to be compared against.

Exit 0 = every property holds; exit 1 = at least one violation, printed by name.
Run with --self-test to prove each mutation turns this guard red.
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "Sources" / "gor" / "Export"
ENC = SRC / "Encoding.swift"
MPV = SRC / "MpvSource.swift"

failures = []


def fail(name, detail=""):
    failures.append(name if not detail else "%s: %s" % (name, detail))


def check(enc, mpv):
    out = []

    def need(name, cond, detail=""):
        if not cond:
            out.append(name if not detail else "%s: %s" % (name, detail))

    # A. the lane and its depth
    need("lane type", "public final class ExportEncodeLane" in enc)
    need("lane depth 1", "private let slot = DispatchSemaphore(value: 1)" in enc)
    need("lane waits on the slot", "    public func submit(_ f: ExportRGBA64Frame) throws {\n        slot.wait()" in enc)
    need("lane single consumer", 'DispatchQueue(label: "gor.export.encode-lane")' in enc)

    # B. the drain
    need("lane drains", "    public func finish() throws {\n        slot.wait(); slot.signal()" in enc)

    # C. the first error wins and is rethrown
    need("error stored once", "if failure == nil { failure = error }" in enc)
    need("error rethrown on submit", "if let e { slot.signal(); throw e }" in enc)
    need("error rethrown at finish", "state.lock(); let e = failure; state.unlock()\n        if let e { throw e }" in enc)

    # D. the route
    need("route uses the lane", "try lane.submit(f); last = f.pts; delivered += 1" in enc)
    need("route drains the lane", "try lane.finish()" in enc)
    need("no inline encode", "try rb.encodeRGBA64(f.data, stride: f.stride, width: f.width, height: f.height, pts: f.pts, duration: f.duration); last" not in enc)

    # E. the measurement moved with it
    need("lane publishes", "ExportEncodeLaneSnapshot.publish(ms: done.ms, frames: done.frames)" in enc)
    need("row reads the lane", "let lane = ExportEncodeLaneSnapshot.last()" in mpv)
    need("row takes deltas", "let laneFrames = lane.frames - lastLaneFrames" in mpv and "let laneMs = lane.ms - lastLaneMs" in mpv)
    need("row encode from lane", mpv.count("let lanePer = laneMs / Double(laneFrames)") == 2,
         "found %d" % mpv.count("let lanePer = laneMs / Double(laneFrames)"))
    need("row encode-call", "lanePer - convPer" in mpv)
    need("row handoff", mpv.count("handoff=%.1f") == 2 and "encodeMs / n" in mpv,
         "found %d" % mpv.count("handoff=%.1f"))
    need("row needs a finished frame", mpv.count("stageCovers, laneFrames > 0 {") == 2)

    # F. a lagging window is marked
    need("lane lag mark", mpv.count(' lane-frames=%d') == 2, "found %d" % mpv.count(' lane-frames=%d'))
    return out


def model():
    """MODEL, not a measurement: the owner's 2026-12-19 17:15:08 cost row, one frame, serial vs depth-1."""
    step, render, readback, encode = 44.3, 50.8, 16.1, 264.5
    frames = 1168
    produce = step + render + readback
    serial = frames * (produce + encode) / 1000.0
    lane = (produce + frames * max(produce, encode)) / 1000.0
    print("MODEL (not a measurement): produce=%.1f ms encode=%.1f ms frames=%d -> serial %.1f s, depth-1 %.1f s, ratio %.2fx"
          % (produce, encode, frames, serial, lane, serial / lane))
    return serial, lane


def main():
    enc = ENC.read_text(encoding="utf-8")
    mpv = MPV.read_text(encoding="utf-8")

    for name in check(enc, mpv):
        fail(name)

    serial, lane = model()
    if not lane < serial:
        fail("model shows no gain", "serial %.1f lane %.1f" % (serial, lane))

    if "--self-test" in sys.argv:
        mutations = [
            ("lane depth 1", enc.replace("DispatchSemaphore(value: 1)", "DispatchSemaphore(value: 4)", 1), mpv),
            ("lane drains", enc.replace("    public func finish() throws {\n        slot.wait(); slot.signal()", "    public func finish() throws {\n        state.lock()", 1), mpv),
            ("no inline encode", enc.replace("try lane.submit(f); last = f.pts", "try rb.encodeRGBA64(f.data, stride: f.stride, width: f.width, height: f.height, pts: f.pts, duration: f.duration); last = f.pts", 1), mpv),
            ("row encode from lane", enc, mpv.replace("let lanePer = laneMs / Double(laneFrames)", "let lanePer = encodeMs / n")),
            ("row handoff", enc, mpv.replace("handoff=%.1f", "handoff=-")),
            ("lane lag mark", enc, mpv.replace(" lane-frames=%d", "")),
            ("error stored once", enc.replace("if failure == nil { failure = error }", "_ = error", 1), mpv),
        ]
        base = (enc, mpv)
        for expected, e2, m2 in mutations:
            if (e2, m2) == base:
                fail("self-test mutation applied", expected)
                continue
            got = check(e2, m2)
            if not any(g == expected or g.startswith(expected + ":") for g in got):
                fail("self-test mutation caught", "%s -> %s" % (expected, got))

    if failures:
        for f in failures:
            print("VIOLATION " + f)
        return 1
    print("FIFO DEPTH 1 GUARD ok: one slot, drain before finish, first error rethrown, route submits, and the cost "
          "row reports the lane's own encode time next to the handoff")
    return 0


if __name__ == "__main__":
    sys.exit(main())
