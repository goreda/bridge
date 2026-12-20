#!/usr/bin/env python3
"""Pin the M1b seek wiring in GorAVEmbeddedSession.swift.

The wiring exists in the tree (SeekLegDriver, built at the seek entry, fed by
17 call sites). Nothing compiles on this host, so this test pins the SHAPE:
the driver is declared once, every stage calls it, the seek tag comes from one
place (seekBegan) and no call site invents a tag of its own.

Exit codes: 0 green, 1 red (shape broke), 4 incomplete checkout (source not in
this tree). ROOT is derived from this file, never from the caller's cwd.

Run: python3 archive/gor/Tests/Structure/seek_wiring_pin_test.py [--source PATH]
"""
import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]

CANDIDATES = [
    "archive/gor/source/gor/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift",
    "archive/gor/source/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift",
    "archive/gor/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift",
    "archive/gor/source/gor/GorAVEmbeddedSession.swift",
]

# stage -> how many call sites the wired session carries
EXPECTED = {
    "seekBegan": 1,
    "videoOutcome": 1,
    "gatePoll": 2,
    "event": 7,
    "tick": 1,
    "phase": 3,
    "gateWindowSeconds": 1,
    "pumpTeardown": 1,
}

failures = []


def check(ok, name, detail=""):
    print(("PASS " if ok else "FAIL ") + name + ((" | " + detail) if detail else ""))
    if not ok:
        failures.append(name)


def resolve_source(explicit):
    if explicit:
        return Path(explicit)
    for rel in CANDIDATES:
        p = ROOT / rel
        if p.is_file():
            return p
    hits = sorted(ROOT.glob("archive/gor/**/GorAVEmbeddedSession.swift"))
    if len(hits) == 1:
        return hits[0]
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--source", default=None)
    args = ap.parse_args()

    src = resolve_source(args.source)
    if src is None or not src.is_file():
        print("INCOMPLETE_CHECKOUT: GorAVEmbeddedSession.swift not found under %s" % ROOT)
        for rel in CANDIDATES:
            print("  tried %s" % rel)
        return 4

    text = src.read_text(encoding="utf-8", errors="replace")
    lines = text.splitlines()
    print("source %s (%d bytes, %d lines)" % (src, len(text.encode("utf-8")), len(lines)))

    # C1 driver declared exactly once
    decl = re.findall(r"private\s+var\s+seekLegDriver\s*:\s*SeekLegDriver\?", text)
    check(len(decl) == 1, "C1 seekLegDriver declared once", "found %d" % len(decl))

    # C2 every stage is called, with the expected number of call sites
    for stage, want in EXPECTED.items():
        got = len(re.findall(r"seekLegDriver\??\.\s*" + stage + r"\b", text))
        check(got == want, "C2 stage %s" % stage, "call sites %d, expected %d" % (got, want))

    # C3 the tag has one source: the seekBegan call at the seek entry
    tag_assign = [(i + 1, l.strip()) for i, l in enumerate(lines)
                  if re.search(r"(?<![\w.])activeSeekTag\s*=[^=]", l)]
    ok3 = len(tag_assign) == 1 and ".seekBegan(" in tag_assign[0][1] and tag_assign[0][1].rstrip().endswith(".tag")
    check(ok3, "C3 activeSeekTag assigned once, from seekBegan(...).tag",
          "assignments %s" % ([n for n, _ in tag_assign] or "none"))

    # C4 every capturedTag argument traces to activeSeekTag: either the property
    # itself or a local alias bound from it (let tag = activeSeekTag). A literal
    # or an unrelated name is an invented tag.
    aliases = set(re.findall(r"let\s+(\w+)\s*=\s*(?:self\.)?activeSeekTag\b", text))
    allowed = {"activeSeekTag", "self.activeSeekTag", "self?.activeSeekTag"} | aliases
    bad4 = []
    for i, l in enumerate(lines):
        for m in re.finditer(r"capturedTag\s*:\s*([^,)]+)", l):
            arg = m.group(1).strip()
            if arg not in allowed:
                bad4.append("%d:%s" % (i + 1, arg))
    check(not bad4, "C4 every capturedTag traces to activeSeekTag",
          ("off-source: " + ", ".join(bad4)) if bad4 else "aliases %s, 0 off-source tags" % (sorted(aliases) or "none"))

    # C5 gatePoll calls carry the tag. The calls span lines, so read each call's
    # full argument list up to its balanced closing paren.
    gp_ok, gp_n, gp_bad = True, 0, []
    for i, l in enumerate(lines):
        if not re.search(r"seekLegDriver\??\.\s*gatePoll\b", l):
            continue
        gp_n += 1
        span, depth = [], 0
        for j in range(i, min(i + 8, len(lines))):
            span.append(lines[j])
            depth += lines[j].count("(") - lines[j].count(")")
            if depth <= 0 and j > i:
                break
        call = " ".join(span)
        m = re.search(r"capturedTag\s*:\s*([^,)]+)", call)
        if not m or m.group(1).strip() not in allowed:
            gp_ok = False
            gp_bad.append(str(i + 1))
    check(gp_ok and gp_n > 0, "C5 gatePoll called with the tag",
          "%d call sites%s" % (gp_n, (", bad at " + ",".join(gp_bad)) if gp_bad else ""))

    # C6 the driver is built once, at the seek entry, with the comparison mode
    build = len(re.findall(r"SeekLegDriver\(", text))
    cmp_mode = len(re.findall(r"gatePollComparison\s*:", text))
    check(build == 1 and cmp_mode == 1, "C6 driver built once with a gate comparison",
          "SeekLegDriver( %d, gatePollComparison: %d" % (build, cmp_mode))

    total = len(re.findall(r"seekLegDriver\??[.\s]", text))
    print("driver references %d (1 declaration + 1 build + 1 guard + %d stage calls)"
          % (total, sum(EXPECTED.values())))
    if failures:
        print("RED: %d check(s) failed: %s" % (len(failures), ", ".join(failures)))
        return 1
    print("GREEN: seek wiring shape pinned")
    return 0


if __name__ == "__main__":
    sys.exit(main())
