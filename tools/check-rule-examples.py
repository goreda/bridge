#!/usr/bin/env python3
"""A rule does not illustrate itself with a real coordinate.

Measured 2026-12-23, three times in one day: a rule forbidding product source in a packet was illustrated with a real
product file name and its byte count; rule 195 the same shape; then the 0320 example in the rules document carried
real product metadata. A rule written from the incident in front of the writer inherits that incident's coordinates,
and a coordinate in a public rule is a disclosure that also teaches the reader the wrong thing - that an example is a
citation.

So: inside a rules document, an example that carries a path, a symbol, a revision-like hex string or a byte count is
refused unless the writer marks it invented. Two markers count, because two are what the desk actually writes:
"invented" (rule 5's "the illustration here is invented on purpose") and "in none of our trees" (rule 12's
"CacheLanePolicy.swift, in none of our trees"). A line that measures the document itself is not an example and is not
refused: a rule may say how many characters the file it lives in has, because a reader can open it and count.

Refused: a coordinate on a line that carries neither marker.
Exempt: the same line or the line above carries a marker; the line names the document being read or "this file" /
"this branch" / "this document"; the line is inside a fenced block whose opening line carries a marker.

Usage: check-rule-examples.py [file ...]   (default: the rules documents in docs/bridge/)
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
DEFAULT = ["docs/bridge/DESK-RULES.md", "docs/bridge/CUT-SOURCE-RULES.md"]
MARKERS = ("invented", "in none of our trees", "not a real", "fictitious", "hypothetical")
SELF = ("this file", "this document", "this branch", "the file this rule lives in")
COORD = [
    ("path", re.compile(r"(?:[\w.-]+/)+(?:Sources|archive/gor)/[\w./-]+\.\w+")),
    ("path", re.compile(r"(?<![\w/])[\w.-]+\.(?:swift|mjs|lua|c|h|rs)\b")),
    ("symbol", re.compile(r"`([A-Z][a-z0-9]*(?:[A-Z][a-z0-9]+)+)`")),
    ("symbol", re.compile(r"(?<![\w`])([A-Z][A-Za-z0-9]+\.swift)\b")),
    ("hex", re.compile(r"\b(?=[0-9a-f]*[0-9])(?=[0-9a-f]*[a-f])[0-9a-f]{7,40}\b")),
    ("bytes", re.compile(r"\b\d{1,3}(?:,\d{3})*\s*(?:bytes|characters)\b")),
]


def marked(line):
    low = line.lower()
    return any(m in low for m in MARKERS)


def self_measured(line, rel):
    low = line.lower()
    return any(s in low for s in SELF) or rel.lower() in low


def scan(path):
    rel = str(path)
    lines = path.read_text(encoding="utf-8").split("\n")
    out = []
    fence_marked = False
    for n, line in enumerate(lines, 1):
        if line.strip().startswith("```"):
            fence_marked = marked(line) if not fence_marked else False
            continue
        if not line.strip() or marked(line) or self_measured(line, rel):
            continue
        if n > 1 and marked(lines[n - 2]):
            continue
        if fence_marked:
            continue
        for kind, rx in COORD:
            m = rx.search(line)
            if m:
                out.append((n, kind, m.group(0), line.strip()[:150]))
                break
    return out


def main(argv):
    paths = [pathlib.Path(a) for a in argv] or [ROOT / d for d in DEFAULT]
    checked = flagged = 0
    for p in paths:
        if not p.exists():
            print(f"RULE_EXAMPLES_MISSING {p}")
            flagged += 1
            continue
        checked += 1
        for n, kind, token, line in scan(p):
            flagged += 1
            print(f"RULE_EXAMPLE_COORDINATE {p}:{n} {kind}={token}")
            print(f"  {line}")
    print(f"RULE_EXAMPLES files={checked} flagged={flagged}")
    if flagged:
        print("  a rule that illustrates itself with a real coordinate is refused: invent the example and say so, "
              "or state the requirement without an example")
    print(f"RULE_EXAMPLES_RED flagged={flagged}" if flagged else f"RULE_EXAMPLES_OK flagged=0 files={checked}")
    return 1 if flagged else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
