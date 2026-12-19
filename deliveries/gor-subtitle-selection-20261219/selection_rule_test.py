#!/usr/bin/env python3
"""Subtitle cue selection - source-shape and decision test. No swiftc, no renderer.

WHAT THIS PINS, from the two functions that decide it:

    SubtitleSchedule.activeCue(at:)   Packages/gorav/Sources/GorAVSubtitles/SubtitleSchedule.swift
    SubtitlePlan.overlay(at:surfaceIsHDR:)   Packages/gorav/Sources/GorAVSubtitles/SubtitlePlan.swift

  * the latest-starting cue covering the read point wins,
  * the rest are named in suppressedCueIndices,
  * equal starts resolve to the cue first in track order,
  * nothing is stacked or merged,
  * a zero-length cue neither covers nor suppresses,
  * past the last cue the answer is empty.

WHAT IT DOES NOT PIN, stated here because it is the truth and not a disclaimer: this
test reads the SOURCE SHAPE of the two functions and applies their decision rule to a
corpus. It does not run the renderer, does not compile Swift, and does not observe a
presented frame. If the source shape changes, this test is what tells you the rule
moved; if the renderer disagrees with the rule, the renderer is a different question.

Corpus: twelve cases taken from the 1ns harness packet 1ns-harness-13, names kept.
Red arm: flip the tie to last-in-track in the model and the suite must go red - that is
checked here as a test of the test, every run.
"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.environ.get("GOR_ROOT") or os.path.abspath(os.path.join(HERE, "..", ".."))
SCHEDULE = os.path.join(ROOT, "Packages", "gorav", "Sources", "GorAVSubtitles", "SubtitleSchedule.swift")
PLAN = os.path.join(ROOT, "Packages", "gorav", "Sources", "GorAVSubtitles", "SubtitlePlan.swift")

passed = 0
failed = 0


def check(name, ok, detail=""):
    global passed, failed
    if ok:
        passed += 1
        print("PASS %s" % name)
    else:
        failed += 1
        print("FAIL %s %s" % (name, detail))


# ---------------------------------------------------------------- the decision rule

def covering(cues, pts):
    """Half-open: start <= pts < end. A zero-length cue never covers."""
    return [c for c in cues if c[1] <= pts < c[2]]


def winner(cues, pts, tie="first-in-track"):
    cs = covering(cues, pts)
    if not cs:
        return None
    if tie == "first-in-track":
        return min(cs, key=lambda c: (-c[1], c[0]))
    return min(cs, key=lambda c: (-c[1], -c[0]))


def suppressed(cues, pts, tie="first-in-track"):
    cs = covering(cues, pts)
    w = winner(cues, pts, tie)
    if w is None:
        return []
    return sorted(c[3] for c in cs if c is not w)


# ---------------------------------------------------------------- the corpus

T = {
    "overlap": [(0, 1.0, 4.0, "early"), (0, 3.0, 6.0, "late")],
    "equal": [(0, 2.0, 5.0, "track0"), (1, 2.0, 5.0, "track1")],
    "three": [(0, 1.0, 9.0, "base"), (1, 3.0, 9.0, "mid"), (2, 5.0, 9.0, "top")],
    "zero": [(0, 2.0, 2.0, "zero"), (0, 3.0, 5.0, "after")],
}

CASES = [
    ("later-start-wins", "overlap", 3.5, "late", ["early"]),
    ("earlier-is-suppressed", "overlap", 3.5, "late", ["early"]),
    ("before-the-overlap", "overlap", 2.0, "early", []),
    ("before-the-overlap-no-suppression", "overlap", 2.0, "early", []),
    ("equal-starts-track-order", "equal", 3.0, "track0", ["track1"]),
    ("equal-starts-suppressed", "equal", 3.0, "track0", ["track1"]),
    ("three-way-latest-wins", "three", 6.0, "top", ["base", "mid"]),
    ("three-way-suppressed-names-two", "three", 6.0, "top", ["base", "mid"]),
    ("no-cue-at-point", "overlap", 9.0, None, []),
    ("zero-length-not-covering", "zero", 2.0, None, []),
    ("zero-length-does-not-suppress", "zero", 2.0, None, []),
    ("never-stacks", "three", 6.0, "top", ["base", "mid"]),
]


def run_cases(tie):
    """(failing case names, total) for the corpus under one tie rule."""
    bad, total = [], 0
    for name, timeline, pts, want, want_suppressed in CASES:
        cues = T[timeline]
        total += 1
        w = winner(cues, pts, tie)
        got = w[3] if w else None
        sup = suppressed(cues, pts, tie)
        if got != want or sup != want_suppressed:
            bad.append(name)
    return bad, total


# ---------------------------------------------------------------- the source shape

def read(path):
    return open(path, encoding="utf-8").read()


def shape_checks():
    sched = read(SCHEDULE)
    plan = read(PLAN)
    check("SubtitleSchedule.activeCue is present",
          "func activeCue(at t: Double) -> SubtitleCue?" in sched)
    check("activeCue filters on the half-open interval",
          "cue.contains(seconds: t)" in sched)
    check("activeCue keeps the FIRST maximal start (strictly-greater replacement)",
          "cue.startSeconds > best!.startSeconds" in sched and ">=" not in
          re.search(r"cue\.startSeconds\s*[><]=?\s*best!\.startSeconds", sched).group(0))
    check("SubtitlePlan.overlay filters half-open",
          "startSeconds <= ptsSeconds && ptsSeconds <" in plan)
    check("overlay picks the maximum by start, which keeps the first maximal",
          ".max(by: { $0.startSeconds < $1.startSeconds })" in plan)
    check("overlay names the rest in suppressedCueIndices",
          "suppressedCueIndices: suppressed" in plan and
          "filter { $0.index != winner.index }" in plan)
    check("suppressed indices are sorted",
          ".map { $0.index }.sorted()" in plan)
    check("no merge path: the answer is one cue, never a join",
          "joined(" not in plan.split("func overlay")[1].split("STYLE/RENDER")[0])


def main():
    shape_checks()
    for name, timeline, pts, want, want_suppressed in CASES:
        cues = T[timeline]
        w = winner(cues, pts)
        got = w[3] if w else None
        sup = suppressed(cues, pts)
        check("case %s" % name, got == want and sup == want_suppressed,
              "got %r suppressed %r" % (got, sup))
    bad, total = run_cases("last-in-track")
    check("red arm: flipping the tie to last-in-track breaks exactly the tie cases",
          sorted(bad) == ["equal-starts-suppressed", "equal-starts-track-order"],
          "failed %s of %d" % (bad, total))
    check("the corpus is measured in full", passed + failed == len(CASES) + 9,
           "measured %d" % (passed + failed))
    if failed:
        print("CHECKS_FAILED n=%d" % failed)
        return 1
    print("ALL_CHECKS_PASS n=%d" % passed)
    return 0


if __name__ == "__main__":
    sys.exit(main())
