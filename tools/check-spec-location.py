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
    "the base, the file and the lines travel in the private assignment",
    "the base, the file, the lines and the code values travel in the private assignment",
    "the base file is not in this packet (rule 196)",
]
# A path on the bridge is not a product coordinate: the packet, the feed, the bridge records, the return
# directories and the snapshots are all named by paths that are public by design. A product path - `Sources/`,
# a `.swift` file - is the finding.
BRIDGE_PREFIXES = ("packets/", "docs/feed/", "docs/bridge/", "returns/", "snapshots/",
                   "install-receipts/", ".private/")


ADDRESS = [
    # a revision: a hex run long enough to be a commit id
    (re.compile(r"\b[0-9a-f]{7,40}\b"), "revision"),
    # a digest
    (re.compile(r"\bsha256\b|\b[0-9a-f]{64}\b", re.I), "digest"),
    # a line reference
    # a line reference, but not a clock time: 05:47 is not a line and never was
    (re.compile(r"(?<![\d:])[:]\d{1,4}(?:-\d{1,4})?(?![:\d])|\blines? \d{1,4}\b", re.I), "line-reference"),
    # a byte count stated as a measurement of a file
    (re.compile(r"\b\d{4,6} bytes\b", re.I), "byte-count"),
]


def addresses(path):
    """The whole file, sanctioned frames included: a revision, a digest, a line reference or a byte count is an address
    wherever it sits. The frames were excusing the header and the packet inventory from the word list, and a revision in a
    Base line used that excuse to sit in the public half for two cuts (main, 2026-12-24)."""
    found = []
    for n, line in enumerate(path.read_text(encoding="utf-8").split("\n"), 1):
        low = line
        for prefix in BRIDGE_PREFIXES:
            low = re.sub(r"[\w./-]*" + re.escape(prefix) + r"[\w./-]*", " ", low)
        for rx, kind in ADDRESS:
            for m in rx.finditer(low):
                found.append((n, kind, m.group(0), line.strip()[:100]))
    return found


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
        for prefix in BRIDGE_PREFIXES:
            low = re.sub(r"[\w./-]*" + re.escape(prefix) + r"[\w./-]*", " ", low)
        for m in PATHY.finditer(low):
            found.append((n, m.group(0), line.strip()[:100]))
    return found


PACKET_BASELINE = Path(__file__).resolve().parent / "packet-location-baseline.txt"


def scan_text(text):
    found = []
    for n, line in enumerate(text.split("\n"), 1):
        low = line
        for phrase in ALLOWED:
            low = re.sub(re.escape(phrase), " ", low, flags=re.I)
        for m in WORDS.finditer(low):
            found.append((n, m.group(0), line.strip()[:100]))
        for m in DEFINITE.finditer(low):
            found.append((n, m.group(0), line.strip()[:100]))
        for prefix in BRIDGE_PREFIXES:
            low = re.sub(r"[\w./-]*" + re.escape(prefix) + r"[\w./-]*", " ", low)
        for m in PATHY.finditer(low):
            found.append((n, m.group(0), line.strip()[:100]))
    return found


def packet_surfaces():
    """Every public file a packet carries that speaks, and the rows that speak for it.

    A packet is public as a whole: the rule that refuses a SPEC which locates the change refuses a README that
    describes the code it sits in, a dependencies file that fingerprints the module, a queue row and a feed
    entry. MANIFEST.tsv is judged structurally instead (manifest_problems), because its rows are the packet's
    own inventory.
    """
    out = []
    for pdir in sorted(ROOT.glob("packets/*/*")):
        if not pdir.is_dir() or pdir.name.endswith("-tombstone"):
            continue
        rel = str(pdir.relative_to(ROOT))
        for name, kind in (("SPEC.md", "spec"), ("README.md", "readme"),
                           ("files/dependencies.txt", "dependencies")):
            f = pdir / name
            if f.is_file():
                # The key carries the kind: one packet can have a clean README and a dependencies file that
                # fingerprints the module, and a key that named only the packet would excuse both.
                out.append((f"{rel}:{kind}", kind, f, None))
    for qname in ("QUEUE-1NS.md", "QUEUE-IN2TINCT.md"):
        q = ROOT / qname
        if not q.is_file():
            continue
        for i, line in enumerate(q.read_text(encoding="utf-8").split("\n"), 1):
            if not (line.startswith("|") and "packets/" in line):
                continue
            cells = [c.strip().strip("`") for c in line.split("|")]
            card = cells[1] if len(cells) > 1 else f"line{i}"
            packet = cells[2] if len(cells) > 2 else ""
            # Keyed by the card and the packet it names, not by the line number: a queue row moves when rows are
            # added above it, and a card can have several rows (each cut of it) that are judged separately.
            out.append((f"{qname}:{card}:{packet}", "queue row", None, line))
    for f in sorted((ROOT / "docs" / "feed" / "specs").glob("*/*")):
        if f.is_file() and f.suffix in (".md", ".json"):
            out.append((str(f.relative_to(ROOT)), "feed entry", f, None))
    return out


def manifest_problems(pdir):
    """A MANIFEST row is the packet's own inventory: every path in it must be one of the packet's files."""
    man = pdir / "MANIFEST.tsv"
    if not man.is_file():
        return []
    problems = []
    own = {"README.md", "SPEC.md", "run.sh"}
    for i, line in enumerate(man.read_text(encoding="utf-8").split("\n")[1:], 2):
        if not line.strip():
            continue
        rel = line.split("\t")[0]
        if rel.startswith("files/") or rel in own:
            continue
        problems.append((i, rel, line.strip()[:100]))
    return problems


def packet_baseline():
    if not PACKET_BASELINE.is_file():
        return set()
    return {l.strip() for l in PACKET_BASELINE.read_text().splitlines() if l.strip() and not l.startswith("#")}


def write_packet_baseline(entries):
    with open(PACKET_BASELINE, "w", encoding="utf-8") as fh:
        fh.write("# Public packet surfaces that already carried location or current-behaviour language when the\n")
        fh.write("# packet-wide pass went in (2026-12-24). One line per surface: the packet directory, the queue row\n")
        fh.write("# keyed by its card, or the feed entry path. Reported on every run, not failed: the list may only\n")
        fh.write("# shrink, and a surface that is not on it fails the cut.\n")
        for key in sorted(entries):
            fh.write(key + "\n")


def packet_pass(report_all):
    """The packet-wide pass: counts per kind, the findings, and a baseline that may only shrink."""
    base = packet_baseline()
    write = "--write-packet-baseline" in sys.argv
    counts, flagged, failed, baselined = {}, {}, [], 0
    seen_flagged = set()
    for where, kind, path, row in packet_surfaces():
        counts[kind] = counts.get(kind, 0) + 1
        if kind == "spec":
            h = hits(path)
        elif row is not None:
            h = scan_text(row)
        else:
            h = scan_text(path.read_text(encoding="utf-8"))
        if not h:
            continue
        flagged[kind] = flagged.get(kind, 0) + 1
        seen_flagged.add(where)
        if where in base:
            baselined += 1
        elif not write:
            failed.append((where, kind, h))
    for pdir in sorted(ROOT.glob("packets/*/*")):
        if not pdir.is_dir() or pdir.name.endswith("-tombstone"):
            continue
        counts["manifest"] = counts.get("manifest", 0) + 1
        probs = manifest_problems(pdir)
        if not probs:
            continue
        flagged["manifest"] = flagged.get("manifest", 0) + 1
        key = str(pdir.relative_to(ROOT)) + "/MANIFEST.tsv"
        seen_flagged.add(key)
        if key in base:
            baselined += 1
        elif not write:
            failed.append((key, "manifest", probs))
    if write:
        write_packet_baseline(seen_flagged)
        print(f"PACKET_LOCATION_BASELINE_WRITTEN {len(seen_flagged)} surfaces")
        return 0
    if report_all or failed:
        for where, kind, h in failed:
            for n, word, line in h[:4]:
                print("PACKET_LOCATION %s %s:%d %r %s" % (kind, where, n, word, line))
    for kind in sorted(counts):
        print("PACKET_LOCATION_KIND %-12s files=%4d flagged=%4d" % (kind, counts[kind], flagged.get(kind, 0)))
    print("PACKET_LOCATION surfaces=%d flagged=%d baselined=%d failed=%d"
          % (sum(counts.values()), sum(flagged.values()), baselined, len(failed)))
    if failed:
        print("PACKET_LOCATION_RED")
        return 1
    print("PACKET_LOCATION_OK")
    return 0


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
    # --packet: the packet-wide pass on its own, gated. precut runs it as its own line so a red packet surface
    # stops the cut even when no SPEC changed.
    if "--packet" in argv:
        return packet_pass(True)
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
        addr = addresses(path)
        if not h and not addr:
            continue
        if addr:
            # an address is not baselined: a revision, a digest, a line reference or a byte count is a measurement of the
            # private tree wherever it sits, and the baseline exists for word-list language that was written before the rule.
            for n, kind, val, line in addr[:8]:
                tag = "SPEC_ADDRESS_BASELINED" if card in base else "SPEC_ADDRESS"
                print("%s %s:%d %s %r %s" % (tag, card, n, kind, val, line))
            # A cut is checked; history is reported. The full-tree pass names every address it can see so the size of the
            # backlog is visible, and only the cut-scoped pass fails on one (main, 2026-12-24: new cuts must not slip
            # through; rewriting a year of packets is not this gate's job).
            if card not in base and changed_only:
                failed.append((card, addr))
        if h:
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
    packet_rc = 0 if changed_only else packet_pass(report_all)
    if failed:
        print("SPEC_LOCATION_RED")
        return 1
    print("SPEC_LOCATION_OK")
    return packet_rc


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
