#!/usr/bin/env python3
"""Pin the pacingClockKind wiring: one live property, one three-token source, one reader on the run line.

GorAVEmbeddedSession.pacingClockKind answers "which clock paced this run", asked of the clock at read
time so a teardown cannot leave a stale value. The answer comes from AudioLegPlan.ClockKind, which has
exactly three cases and no more than was proven: wall, audio-unanchored, audio. gor prints it on its
run line beside the audio status, so a run records which clock paced it.

Nothing compiles on this host, so the test pins the SHAPE and proves its own arms with mutants:
    M1 the print is removed from gor                 -> reader check red
    M2 AudioLegPlan.ClockKind loses a case           -> three-token check red
    M3 a second reader appears in the tree           -> single-reader check red
    M4 the property stops asking the anchor count    -> read-time check red

Exit 0 green, 1 red, 4 incomplete checkout. ROOT comes from this file, never from the caller's cwd.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
GORAV = ROOT / "archive/gor/Sources/gor/Playback/Gorav.swift"
SESSION = ROOT / "archive/gor/Packages/gorav/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift"
PLAN = ROOT / "archive/gor/Packages/gorav/Sources/GorAVCore/AudioLegPlan.swift"
PRINT = "[gorav] pacing "


def block_at(text, pattern):
    m = re.search(pattern, text)
    if not m:
        return None
    depth, i, start = 0, text.index("{", m.start()), m.start()
    while i < len(text):
        if text[i] == "{":
            depth += 1
        elif text[i] == "}":
            depth -= 1
            if depth == 0:
                return text[start:i + 1]
        i += 1
    return None


def clock_kind_raw_values(block):
    out = []
    for line in block.splitlines():
        m = re.search(r"case\s+([A-Za-z_][A-Za-z0-9_]*)\s*(?:=\s*\"([^\"]+)\")?\s*$", line.strip())
        if m:
            out.append(m.group(2) if m.group(2) else m.group(1))
    return out


def checks(gorav, session, plan, other_texts):
    fails = []

    body = block_at(session, r"public var pacingClockKind: String \{")
    if body is None:
        fails.append("session: no live `public var pacingClockKind: String {` property")
    else:
        if "AudioLegPlan.clockKind(" not in body:
            fails.append("session: property does not delegate to AudioLegPlan.clockKind(")
        if "hasAttachedAudioMaster" not in body:
            fails.append("session: property does not ask whether an audio master is attached")
        if "anchorsAccepted" not in body:
            fails.append("session: property does not ask the anchor count, so it cannot tell "
                         "audio-unanchored from audio")
        if "rawValue" not in body:
            fails.append("session: property does not return the enum's rawValue")

    block = block_at(plan, r"public enum ClockKind: String[^{]*\{")
    if block is None:
        fails.append("plan: no `public enum ClockKind: String`")
    else:
        got = clock_kind_raw_values(block)
        want = ["wall", "audio-unanchored", "audio"]
        if got != want:
            fails.append("plan: ClockKind raw values are %s, expected exactly %s" % (got, want))

    lines = gorav.splitlines()
    reads = [i for i, l in enumerate(lines) if PRINT in l and "pacingClockKind" in l]
    if len(reads) != 1:
        fails.append("gor: %d pacing run-line prints, expected 1" % len(reads))
    else:
        n = reads[0]
        if "next.pacingClockKind" not in lines[n]:
            fails.append("gor: the print does not read the session property (next.pacingClockKind)")
        if "context.path" not in lines[n]:
            fails.append("gor: the print does not name the source it paced")
        opens = [i for i, l in enumerate(lines[:n]) if "func open(_ context: SourceContext)" in l]
        if not opens:
            fails.append("gor: the pacing print is not inside open(_ context: SourceContext)")
        else:
            for l in lines[opens[-1] + 1:n]:
                if re.match(r"^    func ", l):
                    fails.append("gor: the pacing print sits outside the open block")
                    break

    stray = [name for name, text in other_texts.items() if "pacingClockKind" in text]
    if stray:
        fails.append("tree: pacingClockKind is read outside gor's run line: %s" % ", ".join(sorted(stray)))
    return fails


def main():
    missing = [str(p.relative_to(ROOT)) for p in (GORAV, SESSION, PLAN) if not p.is_file()]
    if missing:
        print("INCOMPLETE_CHECKOUT missing: %s" % ", ".join(missing))
        return 4
    gorav, session, plan = (p.read_text() for p in (GORAV, SESSION, PLAN))

    others = {str(p.relative_to(ROOT)): p.read_text(errors="replace")
              for p in (ROOT / "archive/gor/Sources").rglob("*.swift") if p.name != "Gorav.swift"}

    fails = checks(gorav, session, plan, others)

    print_lines = [l for l in gorav.splitlines() if PRINT in l and "pacingClockKind" in l]
    mutants = [
        ("M1 no print", gorav.replace(print_lines[0] + "\n", "", 1) if print_lines else gorav,
         session, plan, "gor:"),
        ("M2 case dropped", gorav, session,
         plan.replace('        case audioUnanchored = "audio-unanchored"\n', "", 1), "plan:"),
        ("M3 second reader", gorav, session, plan, "tree:"),
        ("M4 anchor count dropped", gorav,
         session.replace("anchorsAccepted: audio?.pacingCounters?.anchorsAccepted ?? 0", "", 1),
         plan, "session:"),
    ]
    red = []
    for name, g, s, p, want in mutants:
        if name != "M3 second reader" and g == gorav and s == session and p == plan:
            fails.append("mutant %s: the text it removes was not found" % name)
            continue
        ot = dict(others)
        if name.startswith("M3"):
            ot["Sources/gor/Playback/Probe.swift"] = "func probePacing(_ s: GorAVEmbeddedSession) -> String { s.pacingClockKind }"
        got = checks(g, s, p, ot)
        if not got:
            fails.append("mutant %s stayed green" % name)
        elif not any(f.startswith(want) for f in got):
            fails.append("mutant %s went red on the wrong check: %s" % (name, got))
        else:
            red.append(name)

    if fails:
        for f in fails:
            print("FAIL " + f)
        print("FAIL pacingClockKind wiring: %d failed propert(ies)" % len(fails))
        return 1
    print("PASS pacingClockKind wiring: three-token ClockKind, live property asking the clock, one print "
          "on gor's run line inside open(); %d mutants red (%s)" % (len(red), ", ".join(red)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
