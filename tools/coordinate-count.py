#!/usr/bin/env python3
"""Count product coordinates in the bridge's public rows, with the discriminator named.

The rule this counts by (main, 2026-12-27 12:38): a 40-hex token is a HIT only when it is a product coordinate. A
token that resolves as a commit in this repository is a PACKET PIN, which the row is allowed to carry, and it is not a
hit. The first version of this count did not make that distinction, so it read 1977 where the card's own measure read
~1350, and two numbers that measure different sets were being compared - which is the fault this file exists to stop.

So every number here is printed with what it counts, and the pin/hit split is its own column. Nothing in this file
rewrites a row; it measures.

Usage: coordinate-count.py [--rev <rev>] [file ...]
"""
import re
import subprocess
import sys

FILES = ["QUEUE-1NS.md", "QUEUE-IN2TINCT.md", "docs/DISPATCH.tsv", "RETURNS-1NS.md", "RETURNS-IN2TINCT.md",
         "LAB-BOARD.md", "INBOX-1NS.md", "INBOX-IN2TINCT.md", "INBOX-1NSTINCT.md", "INBOX-GOR.md",
         "INBOX-GORAV.md", "INBOX-MIDDOTS.md"]
# A named column whose whole job is to carry a pin. A token here is never a hit, whatever it resolves to.
PIN_COLUMNS = {"packet_commit", "superseded_packet_commit", "landing_commit", "pin", "packet"}
SHA40 = re.compile(r"\b[0-9a-f]{40}\b")
PATTERNS = {
    "file:line": re.compile(r"\b[A-Za-z0-9_+-]+\.swift:\d+"),
    "Sources/": re.compile(r"\bSources/[A-Za-z0-9_+-]+"),
    "bytes": re.compile(r"\b\d+\s*(?:B|bytes)\b"),
}


def resolves(token):
    return subprocess.run(["git", "cat-file", "-e", "%s^{commit}" % token], cwd=".", capture_output=True).returncode == 0


def read(rev, path):
    if rev is None:
        try:
            return open(path, encoding="utf-8", errors="replace").read()
        except OSError:
            return None
    r = subprocess.run(["git", "show", "%s:%s" % (rev, path)], capture_output=True, text=True)
    return r.stdout if r.returncode == 0 else None


def free_text(text, path):
    """The text with named pin columns removed, so a pin in its own column cannot be counted as a hit."""
    if not path.endswith(".tsv"):
        return text
    out = []
    head = None
    for line in text.split("\n"):
        cells = line.split("\t")
        if head is None:
            head = cells
            out.append(line)
            continue
        keep = [c for i, c in enumerate(cells) if i >= len(head) or head[i].strip() not in PIN_COLUMNS]
        out.append("\t".join(keep))
    return "\n".join(out)


def main(argv):
    rev = None
    files = []
    i = 0
    while i < len(argv):
        if argv[i] == "--rev":
            rev = argv[i + 1]
            i += 2
            continue
        files.append(argv[i])
        i += 1
    files = files or FILES
    total_hits = total_pins = 0
    print("rule: a 40-hex token that resolves as a commit in this repository is a packet pin, not a hit; a token in a "
          "named pin column is never a hit; the three other patterns are hits wherever they appear")
    for f in files:
        text = read(rev, f)
        if text is None:
            continue
        body = free_text(text, f)
        counts = {k: len(v.findall(body)) for k, v in PATTERNS.items()}
        tokens = set(SHA40.findall(body))
        pins = {t for t in tokens if resolves(t)}
        hits = tokens - pins
        total = sum(counts.values()) + len(hits)
        total_hits += total
        total_pins += len(pins)
        print("%-24s hits=%-5d (file:line %-4d Sources/ %-4d bytes %-4d sha %-3d) pins=%d"
              % (f, total, counts["file:line"], counts["Sources/"], counts["bytes"], len(hits), len(pins)))
    print("COORDINATES hits=%d pins=%d (pins are allowed by the rule and are not part of hits)" % (total_hits, total_pins))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
