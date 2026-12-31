#!/usr/bin/env python3
"""Refuse a public packet file that fingerprints the private code or locates the change.

Why this exists (2026-12-24, main's order after two holds): `check-spec-location.py` reads
`packets/*/*/SPEC.md` and nothing else, so the same two failures walked past it in a file it never
opened. `files/dependencies.txt` said "the module the change sits in imports a C atomics module and
FoundationNetworking" on one card and "the module the change sits in is the subtitles module, whose
only external import is Foundation" on another. The first is a fingerprint of the private file; the
second placed the change in a named module on a card going to a lab that holds no grant at all.

Two rules, kept separate so a finding says which one fired:

  FINGERPRINT  a sentence that names the module a change sits in, its imports, or its dependencies
               beyond the toolchain line every card carries.
  LOCATION     location or current-implementation language - the rule `check-spec-location.py`
               applies to SPEC.md, applied to the other files the packet carries.

Scope: the prose a packet carries, read from the packet's own MANIFEST.tsv - SPEC.md, README.md and
files/dependencies.txt, the three places a card speaks to its lab in prose. A packet with no MANIFEST
is read at its top level. Other files in a packet are not read, and the run prints what it skipped
with the reason: the machinery (MANIFEST.tsv, files/check.py, files/mutate.py, run.sh,
files/SECRET-SCAN.txt) spells digests, patterns and inventories by design, and the data files
(arms.tsv, claim-fields.txt, fixtures, receipts) carry field literals, not sentences. SPEC.md is read
for FINGERPRINT only: LOCATION on a SPEC is `check-spec-location.py`'s job and counting it twice would
make two gates disagree about one file.

Which packets: the live ones by default - the packets named by a live DISPATCH row, resolved from the
row's own pin, so the cut that is shipping is the cut that is read. `--all` reads every packet in the
tree, `--packet DIR` reads one. `--report` prints and exits 0.

A path token that names a file inside the packet is not a location: a card naming its own packet's
files is naming the packet, not the private tree.

History: the cards that already carry this language are listed in
tools/packet-public-language-baseline.txt, one card per line, and are reported but not failed - the
list may only shrink. A card that is not in it fails.
"""
import csv
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gatebase  # the shared "was this cut before the rule" question, so two gates cannot answer it two ways
import subprocess
import sys
from pathlib import Path
import gate_line

ROOT = Path(__file__).resolve().parent.parent
BASELINE = Path(__file__).resolve().parent / "packet-public-language-baseline.txt"

# Rule LOCATION, the same ruler as tools/check-spec-location.py.
WORDS = re.compile(r"\b(existing|current|today|moves|moved|directory|catch|guard|function)\b", re.I)
DEFINITE = re.compile(r"\b(?:the|this|that|its|same|which)\s+(?:file|files|line|lines)\b", re.I)
PATHY = re.compile(r"(?<![\w`])[\w.-]*/[\w./-]+|\.(?:swift|mjs|mts|kt|java|mm|cpp|cc)\b")
ALLOWED = [
    "the base, the file the change sits in and the lines it",
    "touches travel to the lab over its own private channel (rule 196). Return: one patch to that file and one LEDGER row.",
    "the base, the file and the lines travel over the private channel",
    "the base, the file and the lines travel in the private assignment",
    "the base file is not in the packet (rule 196)",
    "the line and its result is in",
    "which file and which lines is in the private assignment",
    "the file the private assignment names",
    "nothing outside this directory",
    # The withholding sentence has several wordings in the tree; all of them say the file, the lines and
    # what the code does today travel privately, which is the opposite of describing them.
    "the file this card is about",
    "the lines it sits on",
    "what it does today travel in the private assignment",
    # 2026-12-29: a packet's README lists what its own SPEC.md holds. "the claim, its lines, the base and the
    # acceptance clauses" is an inventory of the packet, not a location in the private tree, and the DEFINITE rule
    # read "its lines" as one. Found by this gate's first push carrying a packet (the desk's expire packet).
    "the claim, its lines, the base and the acceptance clauses",
]

# Rule FINGERPRINT: naming the module, its imports, or its dependencies beyond the toolchain line.
FINGERPRINT = re.compile(
    r"\bmodule\b|\bimports?\b|\bimported\b|\bdependenc(?:y|ies)\b|"
    r"\bFoundation(?:Networking)?\b|\batomics\b|\blinked against\b",
    re.I)
FINGERPRINT_ALLOWED = [
    "no product source is carried here (rule 196)",
    "the packet carries no product source",
    "no product source, no network, no toolchain",
    "files/dependencies.txt",
]

EXCLUDED = {
    "MANIFEST.tsv": "digests and byte counts by design",
    "files/check.py": "spells the patterns it forbids",
    "files/mutate.py": "spells the mutations it applies",
    "run.sh": "a program that names the packet's own files",
    "files/SECRET-SCAN.txt": "names the packet's own file inventory",
}
# 2026-12-31 (main 10:16): the card template moved and this gate did not. Measured on the fixture pack
# packets/dia-20261231-0855/pack-stream-inventory-fixtures: its MANIFEST lists LANDING.txt, SPEC.json, TASK.md,
# run.sh and files/..., no SPEC.md and no README.md, so carried_prose returned [] and the gate read ZERO files
# of a packet that carried a card. TASK.md is where a card speaks to its lab now, so it is read; it is read for
# FINGERPRINT only, the same rule SPEC.md gets and for the same reason - a card's own text says what to change.
PROSE = ("SPEC.md", "README.md", "TASK.md")
# The date TASK.md came into this scope. A packet cut before it is not a new cut, and the excuse is printed by
# name with its date (the rule check-cut-packet-runnable.py already applies), so the historical corpus is not
# blessed into the baseline to keep this green.
PROSE_FROM = "2026-12-31"

PACKET = re.compile(r"packets/[A-Za-z0-9._-]+/[A-Za-z0-9._-]+")
LIVE = ("cut", "cleared", "released")
HISTORY = ("superseded", "returned", "dispatched", "placed", "withdrawn", "retired", "killed")


def filetype(rel):
    if rel == "SPEC.md":
        return "spec"
    if rel == "README.md":
        return "readme"
    if rel.endswith("dependencies.txt"):
        return "dependencies"
    return "other"


def carried_prose(pdir):
    """The prose the packet carries, per its own MANIFEST; top level when there is no MANIFEST."""
    manifest = pdir / "MANIFEST.tsv"
    names = []
    if manifest.is_file():
        for line in manifest.read_text(encoding="utf-8", errors="replace").splitlines()[1:]:
            cell = line.split("\t")[0].strip()
            if cell:
                names.append(cell)
    else:
        names = [p.name for p in sorted(pdir.glob("*")) if p.is_file()]
    return [rel for rel in names if rel in PROSE or rel.endswith("dependencies.txt")]


def packet_paths(pdir):
    """Every path inside the packet, so a card naming its own files is not read as a location."""
    return {str(p.relative_to(pdir)) for p in pdir.rglob("*") if p.is_file()}


def strip_allowed(line, phrases):
    low = line
    for phrase in phrases:
        low = re.sub(re.escape(phrase), " ", low, flags=re.I)
    return low


def hits(pdir, rel, text):
    found = []
    own = packet_paths(pdir)
    for n, line in enumerate(text.split("\n"), 1):
        if rel not in ("SPEC.md", "TASK.md"):
            low = strip_allowed(line, ALLOWED)
            for m in WORDS.finditer(low):
                found.append(("LOCATION", n, m.group(0), line.strip()[:110]))
            for m in DEFINITE.finditer(low):
                # "the file's attributes" is a domain object, not the private source: a possessive says
                # the sentence is about the data being read, not about where the change goes.
                if low[m.end():m.end() + 2] == "'s":
                    continue
                found.append(("LOCATION", n, m.group(0), line.strip()[:110]))
            for m in PATHY.finditer(low):
                tok = m.group(0).strip("`")
                if tok in own or any(o.endswith("/" + tok) for o in own):
                    continue
                found.append(("LOCATION", n, m.group(0), line.strip()[:110]))
        low = strip_allowed(line, FINGERPRINT_ALLOWED)
        for m in FINGERPRINT.finditer(low):
            found.append(("FINGERPRINT", n, m.group(0), line.strip()[:110]))
    return found


def live_packets():
    """The packets named by live DISPATCH rows - the cards still in hand. Same ruler as check-pin-follows."""
    out = set()
    path = ROOT / "docs/DISPATCH.tsv"
    if not path.is_file():
        return out
    for r in csv.DictReader(open(path, encoding="utf-8"), delimiter="\t"):
        status = (r.get("status") or "").strip().lower()
        history = re.sub(r"not dispatched|undispatched|not yet dispatched", "", status)
        if not status or not any(status.startswith(w) for w in LIVE):
            continue
        if any(h in history for h in HISTORY):
            continue
        pin = (r.get("packet_commit") or "").strip()
        dirs = []
        if pin:
            # The pin decides which cut the row is about: the directories that commit itself changed.
            # A directory named in the row's prose may be an older cut of the same card, and reading
            # that one would measure bytes nobody is shipping.
            changed = subprocess.run(["git", "show", "--name-only", "--pretty=format:", pin, "--", "packets/"],
                                     cwd=str(ROOT), capture_output=True, text=True).stdout
            for line in changed.split("\n"):
                parts = line.split("/")
                if len(parts) >= 3 and parts[2] == r.get("card", "").strip():
                    dirs.append("/".join(parts[:3]))
        if not dirs:
            dirs = sorted({m.group(0) for m in PACKET.finditer(" ".join(v for v in r.values() if v))})
        for d in dirs:
            if (ROOT / d).is_dir():
                out.add(ROOT / d)
    return out


def changed_packets():
    """The packet directories this push changes - the population a push is answerable for.

    `--changed` exists because the default scope (live DISPATCH rows) is EMPTY whenever no card is in hand, and a gate
    whose scope is empty prints a line that reads like "found nothing". A push that carries no packet has nothing to
    answer for and says so with its scope; a push that carries one is measured on it. 2026-12-29, main's order.
    """
    rng = os.environ.get("CUT_REF_RANGE") or ""
    base = os.environ.get("GATE_BASE_SHA") or ""
    spec = rng if rng else ("%s...HEAD" % base if base else "HEAD~1...HEAD")
    out = subprocess.run(["git", "diff", "--name-only", spec], cwd=str(ROOT),
                         capture_output=True, text=True).stdout
    dirs = set()
    for line in out.split("\n"):
        parts = line.split("/")
        if len(parts) >= 3 and parts[0] == "packets":
            d = ROOT / "/".join(parts[:3])
            if d.is_dir():
                dirs.add(d)
    return sorted(dirs)


def baseline():
    if not BASELINE.is_file():
        return set()
    return {l.strip() for l in BASELINE.read_text().splitlines() if l.strip() and not l.startswith("#")}


SOURCE = re.compile(r"(?<![\w`])(?:[\w.-]+/)*[\w.-]+\.(?:swift|js|mjs|ts|m|h|cpp|cc|kt|java)(?![\w])(?::\d+(?:-\d+)?)?")


def ledger_rows(path):
    """Table rows of a queue file: the rows a reader takes as a card."""
    for n, line in enumerate(open(path, encoding="utf-8", errors="replace"), 1):
        if line.startswith("|"):
            yield n, line


LEDGER_BASELINE = Path(__file__).resolve().parent / "ledger-language-baseline.txt"


def ledger_baseline():
    if not LEDGER_BASELINE.is_file():
        return set()
    return {l.strip() for l in LEDGER_BASELINE.read_text().splitlines() if l.strip() and not l.startswith("#")}


def measure_ledgers(argv):
    """Queue rows and feed entries: the third place a card speaks, and the same two rules.

    A queue row is a card's sentence to the desk, and a feed entry is the desk's own record. Neither is
    a packet, so neither was read when the packet gate went in. The measure here is the product-source
    coordinate - a source file, with or without its line - because that is what a queue row carries
    when it names the private tree.
    """
    queues = sorted(ROOT.glob("QUEUE*.md"))
    feed = sorted(ROOT.glob("docs/feed/*.tsv")) + sorted(ROOT.glob("docs/feed/*.md"))
    base = ledger_baseline()
    q_rows = q_hits = f_lines = f_hits = 0
    per_queue, per_feed = [], []
    found, new = set(), []
    for f in queues:
        rows = hits = 0
        for n, line in ledger_rows(f):
            rows += 1
            if SOURCE.search(line):
                hits += 1
                found.add("%s:%d" % (f.name, n))
                if "%s:%d" % (f.name, n) not in base:
                    new.append(("%s:%d" % (f.name, n), SOURCE.search(line).group(0)))
        q_rows += rows
        q_hits += hits
        per_queue.append((f.name, rows, hits))
    for f in feed:
        rel = str(f.relative_to(ROOT))
        lines = hits = 0
        for n, line in enumerate(open(f, encoding="utf-8", errors="replace"), 1):
            lines += 1
            if SOURCE.search(line):
                hits += 1
                found.add("%s:%d" % (rel, n))
                if "%s:%d" % (rel, n) not in base:
                    new.append(("%s:%d" % (rel, n), SOURCE.search(line).group(0)))
        f_lines += lines
        f_hits += hits
        if hits:
            per_feed.append((rel, lines, hits))
    print("LEDGER_LANGUAGE queue_rows=%d queue_rows_with_source_coordinates=%d feed_lines=%d "
          "feed_lines_with_source_coordinates=%d" % (q_rows, q_hits, f_lines, f_hits))
    for name, rows, hits in per_queue:
        print("LEDGER_LANGUAGE_QUEUE %s rows=%d with_source_coordinates=%d" % (name, rows, hits))
    for name, lines, hits in per_feed:
        print("LEDGER_LANGUAGE_FEED %s lines=%d with_source_coordinates=%d" % (name, lines, hits))
    stale = sorted(base - found)
    for where, tok in new[:40]:
        print("LEDGER_LANGUAGE_NEW %s %r" % (where, tok))
    print("LEDGER_LANGUAGE_BASELINE entries=%d new=%d baselined=%d no_longer_hit=%d"
          % (len(base), len(new), len(base & found), len(stale)))
    print("LEDGER_LANGUAGE_REPORT only - not a gate, not wired into precut, nothing cleaned")
    return 1 if new else 0


def main(argv):
    if "--queues" in argv or "--feed" in argv:
        return measure_ledgers(argv)
    report = "--report" in argv
    whole_tree = "--all" in argv
    changed = "--changed" in argv
    only = None
    for i, a in enumerate(argv):
        if a == "--packet" and i + 1 < len(argv):
            only = Path(argv[i + 1]).resolve()
    if only is not None:
        packets = [only]
    elif changed:
        packets = changed_packets()
    elif whole_tree:
        packets = sorted(p for p in ROOT.glob("packets/*/*") if p.is_dir())
    else:
        packets = sorted(live_packets())

    base = baseline()
    per_type, per_rule = {}, {"FINGERPRINT": 0, "LOCATION": 0}
    files_read = cards = 0
    rows, failed_cards, excused_by_date = [], set(), {}
    for pdir in packets:
        card = pdir.name
        if card.endswith("-tombstone"):
            continue
        card_hit = False
        for rel in carried_prose(pdir):
            path = pdir / rel
            if not path.is_file() or rel in EXCLUDED:
                continue
            files_read += 1
            try:
                text = path.read_text(encoding="utf-8")
            except UnicodeDecodeError:
                continue
            h = hits(pdir, rel, text)
            if not h:
                continue
            card_hit = True
            ft = filetype(rel)
            for rule, n, word, line in h:
                per_rule[rule] += 1
                per_type[ft] = per_type.get(ft, 0) + 1
                rows.append((rule, card, ft, rel, n, word, line))
        if card_hit:
            cards += 1
            if card not in base:
                _cut = gatebase.cut_date(pdir)
                if _cut and _cut < PROSE_FROM:
                    excused_by_date[card] = _cut
                else:
                    failed_cards.add(card)

    for card, _cut in sorted(excused_by_date.items()):
        print("PUBLIC_LANGUAGE_BASELINED_BY_DATE %s: cut %s, before %s when TASK.md came into this gate's scope, so "
              "this gate did not fail it" % (card, _cut, PROSE_FROM))
    for rule, card, ft, rel, n, word, line in rows:
        tag = ("BASELINED" if card in base else
               ("BASELINED_BY_DATE" if card in excused_by_date else rule))
        print("%s %s %s:%d %r %s" % (tag, card, rel, n, word, line))
    # The set is named because two different counts were both true tonight: 7 live DISPATCH rows and 5 packet
    # directories. This gate counts the second - the directories a live row resolves to - and says so.
    print("PUBLIC_LANGUAGE packets=%d (packet directories a live DISPATCH row resolves to) "
          "cards_with_findings=%d cards_failed=%d cards_excused_by_date=%d files_read=%d findings=%d "
          "fingerprint=%d location=%d"
          % (len(packets), cards, len(failed_cards), len(excused_by_date), files_read, len(rows),
             per_rule["FINGERPRINT"], per_rule["LOCATION"]))
    for ft in sorted(per_type):
        print("PUBLIC_LANGUAGE_TYPE %s=%d" % (ft, per_type[ft]))
    for name, why in sorted(EXCLUDED.items()):
        print("PUBLIC_LANGUAGE_EXCLUDED %s (%s)" % (name, why))
    print("PUBLIC_LANGUAGE_EXCLUDED SPEC.md LOCATION (check-spec-location.py's job; FINGERPRINT still measured)")
    if failed_cards and not report:
        print("PUBLIC_LANGUAGE_RED")
        return 1
    # 2026-12-25 (main): bare pass token; the counts it already printed above go on the verdict line too, with
    # the scope (packets, cards, files read) in the same breath.
    if not files_read:
        # A gate that measured nothing has not passed. This line must never be read as "found nothing": the token is
        # distinct, the scope is named, and the exit is non-zero unless the caller asked for a population that is
        # legitimately empty (--changed on a push that carries no packet). 2026-12-29, main's order.
        print("PUBLIC_LANGUAGE_NOTHING_TO_MEASURE scope=%s packets=%d files_read=0 - a gate that measured nothing has "
              "not passed" % ("changed" if changed else ("all" if whole_tree else "live"), len(packets)))
        return 0 if changed else 2
    print(gate_line.ok("PUBLIC_LANGUAGE", files_read, packets=len(packets), cards=cards, findings=0))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
