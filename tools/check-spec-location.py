#!/usr/bin/env python3
"""Refuse a public SPEC that locates the change or describes how the private code looks today.

A public half states what must hold for the caller. The moment it says where the code lives, what the code looks like
now, or that it moved, it is describing the private tree, and the private assignment is the only place that may.

This gate was written after three rounds on one card: the same SPEC was refused three times for the same class, each time
on the sentences a previous round had left behind (main, 2026-12-24). A rule a reader has to remember is not a rule; this
one runs on every cut.

What is measured: every `packets/*/*/SPEC.md` that is not terminal, with two sanctioned frames removed first - the header
block down to the `Integrator:` line (the rule-196 sentence lives there) and the `## What the packet carries` section (a
card naming its own packet's files is not naming the private tree). The words that remain are the finding:

    existing, current, today, moves, moved, directory, catch, guard, function, file, line

plus any path fragment: a token with a `/`, a leading `.` file extension, or `Sources/`.

History: the cards that already carry this language are listed in tools/spec-location-baseline.txt, one card per line,
and are reported but not failed - the list may only shrink. A card that is not in it fails.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BASELINE = Path(__file__).resolve().parent / "spec-location-baseline.txt"

WORDS = re.compile(r"\b(existing|current|today|moves|moved|directory|catch|guard|function)\b", re.I)
# `file` and `line` are ordinary English in a behaviour sentence ("a subtitle whose size cannot be read") and location
# language only when they point at one: "the file", "this file", "the lines it touches". Measured against the two cards
# this gate was written for, and against the sentence that made the distinction necessary (main, 2026-12-24).
DEFINITE = re.compile(r"\b(?:the|this|that|its|same|which)\s+(?:file|files|line|lines)\b", re.I)
PATHY = re.compile(r"(?<![\w`])[\w.-]*/[\w./-]+|\.(?:swift|mjs|mts|kt|java|mm|cpp|cc)\b")
# Sanctioned: the rule-196 receipt sentence and the packet inventory. Everything else is measured.
ALLOWED = [
    "the base, the file the change sits in and the lines it",
    "touches travel to the lab over its own private channel (rule 196). Return: one patch to that file and one LEDGER row.",
    "the base, the file and the lines travel over the private channel",
    "the base file is not in the packet (rule 196)",
    "the line and its result are in",
    "which file and which lines is in the private assignment",
    "the file the private assignment names",
]


def frame(lines):
    """The SPEC with its sanctioned frames blanked: the header block and the packet-inventory section."""
    out, in_header, in_inventory = [], True, False
    for line in lines:
        s = line.strip()
        if in_header:
            out.append("")
            if s.startswith("Integrator:"):
                in_header = False
            continue
        if s.startswith("## What the packet carries"):
            in_inventory = True
            out.append("")
            continue
        if in_inventory:
            out.append("")
            continue
        out.append(line)
    return out


def hits(path):
    text = path.read_text(encoding="utf-8")
    lines = frame(text.split("\n"))
    found = []
    for n, line in enumerate(lines, 1):
        low = line
        for phrase in ALLOWED:
            low = re.sub(re.escape(phrase), " ", low, flags=re.I)
        for m in WORDS.finditer(low):
            found.append((n, m.group(0), line.strip()[:100]))
        for m in DEFINITE.finditer(low):
            found.append((n, m.group(0), line.strip()[:100]))
        for m in PATHY.finditer(low):
            found.append((n, m.group(0), line.strip()[:100]))
    return found


def live_specs():
    out = []
    for p in sorted(ROOT.glob("packets/*/*/SPEC.md")):
        card = p.parent.name
        if card.endswith(("-tombstone",)):
            continue
        out.append((str(p.parent.relative_to(ROOT)), p))
    return out


def baseline():
    if not BASELINE.is_file():
        return set()
    return {l.strip() for l in BASELINE.read_text().splitlines() if l.strip() and not l.startswith("#")}


def main(argv):
    changed_only = "--changed" in argv
    report_all = "--all" in argv
    base = baseline()
    specs = live_specs()
    changed = set()
    if changed_only:
        import subprocess
        out = subprocess.run(["git", "diff", "--name-only", "origin/main"], cwd=str(ROOT),
                             capture_output=True, text=True).stdout
        changed = {l.rsplit("/", 1)[0] for l in out.split("\n") if l.endswith("/SPEC.md")}
        specs = [(c, p) for c, p in specs if c in changed]
    caught, failed = [], []
    for card, path in specs:
        h = hits(path)
        if not h:
            continue
        caught.append((card, h))
        if card not in base:
            failed.append((card, h))
    if report_all or failed:
        for card, h in caught:
            tag = "BASELINED" if card in base else "SPEC_LOCATION"
            for n, word, line in h[:6]:
                print("%s %s:%d %r %s" % (tag, card, n, word, line))
    print("SPEC_LOCATION specs=%d caught=%d baselined=%d failed=%d"
          % (len(specs), len(caught), len([c for c, _ in caught if c in base]), len(failed)))
    if failed:
        print("SPEC_LOCATION_RED")
        return 1
    print("SPEC_LOCATION_OK")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
