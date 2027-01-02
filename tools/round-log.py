#!/usr/bin/env python3
"""Write the round's own line into docs/bridge/BRIDGE-LOG.md.

Main, 2026-12-27: a public liveness line that depends on someone remembering to type it is fragile, and it was
measured that way - the log went silent at round 366 (2026-12-26 20:07) while the desk ran every round and reported
each one, because no tool wrote the file and the desk stopped. The round writes its line now: this script measures the
round's numbers, numbers the line itself, and appends it. The desk writes by hand only the exception - a sentence the
numbers cannot carry.

Format is the file's own: `round N | <stamp> +03 | desk seat (croupier) | <headline>` and then the numbers.

Usage:
  python3 tools/round-log.py --base <sha> [--headline TEXT] [--note TEXT] [--dry-run]
"""
import argparse
import datetime
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
LOG = ROOT / "docs" / "bridge" / "BRIDGE-LOG.md"


def run(args):
    r = subprocess.run([sys.executable] + args, capture_output=True, text=True, cwd=str(ROOT))
    out = (r.stdout or "").strip().split("\n")
    return out[-1] if out else ""


def last_round(text):
    nums = [int(m.group(1)) for m in re.finditer(r"^round (\d+)", text, re.M)]
    return max(nums) if nums else 0


def field(line, key):
    m = re.search(r"\b%s=([^\s,]+)" % re.escape(key), line or "")
    return m.group(1) if m else "?"


def cut_undispatched():
    """Cards that exist as packets and were never dispatched: a MANIFEST without a dispatched_at.

    A cut card that was never sent leaves the same trace as no card at all - a packet and no dispatch time - and a
    dispatched count of zero reads as an idle desk either way. This names that third state instead of folding it into
    the dispatched count.
    """
    import csv
    import glob
    import os
    dirs = [m for m in glob.glob("packets/dia-*/*/MANIFEST.tsv")]
    sent = {}
    with open("docs/DISPATCH.tsv", encoding="utf-8") as fh:
        for row in csv.DictReader(fh, delimiter="\t"):
            card = (row.get("card") or "").strip()
            if card and (row.get("dispatched_at") or "").strip():
                sent[card] = True
    # One card can have several packet directories, and one of them may have been cut after the card went out. A card
    # is unsent only when none of its rows carries a dispatch time; counting directories would report a sent card as
    # unsent because a duplicate directory exists.
    return [d for d in dirs if os.path.basename(os.path.dirname(d)) not in sent]


RETURNS_RE = re.compile(r"returns (\d+) (?:unmarked|no_pull_evidence) (\d+)")


def parse_returns(round_line):
    """(returns, no_pull_evidence) from a round line, under either name the counter has had.

    2027-01-02: the counter is `no_pull_evidence`. Lines already in the log say `unmarked`, and those lines are the
    record, so the reader takes both and the writer prints one.
    """
    m = RETURNS_RE.search(round_line or "")
    return (m.group(1), m.group(2)) if m else (None, None)


def returns_clause(n, m):
    """The sentence the log writes for that counter. One implementation, used by the writer and by --self-test."""
    return ("returns %s no_pull_evidence %s - the column is hand-stamped and has no evidence source, so this number "
            "does not fall when work is done" % (n, m))


def _self_test():
    """Two fixtures, both printed, so a person running it sees what it saw rather than a verdict alone."""
    cases = (("a round line written before the rename", "commit abc | rows 1 | returns 504 unmarked 7"),
             ("a round line written after it", "commit abc | rows 1 | returns 504 no_pull_evidence 7"))
    ok = True
    for label, line in cases:
        n, m = parse_returns(line)
        clause = returns_clause(n, m)
        good = (n, m) == ("504", "7") and "no_pull_evidence" in clause and "unmarked" not in clause
        print("%s %s\n    read: %s\n    wrote: %s" % ("OK  " if good else "FAIL", label, line, clause))
        ok = ok and good
    print("SELF_TEST_OK" if ok else "SELF_TEST_FAILED")
    return 0 if ok else 1


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    # --base is required for a real run and not for --self-test, which reads no tree: the check moved into the
    # body so that a self-test cannot be the thing that needs a commit id to prove a regex.
    ap.add_argument("--base", default="", help="the commit the round measured (required unless --self-test)")
    ap.add_argument("--headline", default="", help="one clause naming what the round did, if anything moved")
    ap.add_argument("--note", default="", help="a sentence the numbers cannot carry; written as its own paragraph")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--self-test", action="store_true",
                    help="prove the reader takes both names and the writer prints one, then exit")
    a = ap.parse_args()
    if a.self_test:
        return _self_test()
    if not a.base:
        ap.error("--base is required: the round line names the commit it measured")

    queue = run(["tools/queue-state.py"])
    two_h = run(["/home/sandbox/work/cuts2h.py"])
    pins = run(["/home/sandbox/work/pin-split.py"])
    acc = run(["tools/dispatch-status.py", "--acceptance"])
    # One call: it takes about twenty seconds and reading it twice would double the round's cost for nothing.
    croup_first = ""
    r = subprocess.run([sys.executable, "tools/verify-croupier.py", "--gor-repo", "/home/sandbox/work/gorav",
                        "--instinct-repo", "/home/sandbox/work/instinct"], capture_output=True, text=True, cwd=str(ROOT))
    for line in (r.stdout or "").split("\n"):
        if line.startswith("commit "):
            croup_first = line
            break
    m = re.search(r"packets (\d+) unrowed (\d+)", croup_first)
    d = re.search(r"deliveries (\d+) unrowed (\d+)", croup_first)
    ret = RETURNS_RE.search(croup_first)
    wrong = re.search(r"wrong sha: bridge (\d+) gorav (\d+) instinct (\d+)", (r.stdout or ""))
    head_rem = re.search(r"HEAD_REMAINDER files=(\d+)", (r.stdout or ""))

    text = LOG.read_text(encoding="utf-8")
    n = last_round(text) + 1
    stamp = datetime.datetime.now().strftime("%Y-%m-%d %H:%M")
    # "nothing new" is a claim about the queue as much as about the tree: a round that says it while the queue holds
    # two unbuilt cards is the same fault as a bare count. The default names the queue's own state instead.
    pending = field(queue, "pending")
    headline = a.headline.strip() or ("nothing new" if pending == "0"
                                      else "queue holds %s card(s) cut and not landed; no new arrival" % pending)
    numbers = (
        "Base `%s`. placed %s (product files in HEAD that no ledger row covers; HEAD_REMAINDER files=%s), "
        "pulled %s (%s), deliveries %s unrowed %s, "
        "wrong sha %s/%s/%s, queue pending %s full_packet %s not_built %s landing_assertion %s, "
        "pin_packets_2h %s cards_dispatched_2h %s returns_received_2h %s, pins unbound missing %s wrong %s, "
        "acceptance unrecorded %s accepted-pending-landing %s landed %s derived-not-verified %s unjudgeable %s "
        "nothing-to-land %s no-ledger %s unmeasurable-here %s pending-measurement %s (these are rows=, not cards=; "
        "the ledger holds one row per dispatch, so a card that went out twice counts twice)."
        % (a.base,
           head_rem.group(1) if head_rem else "?", head_rem.group(1) if head_rem else "?",
           "0" if ret and ret.group(2) == "0" else "?",
           returns_clause(ret.group(1) if ret else "?", ret.group(2) if ret else "?"),
           d.group(1) if d else "?", d.group(2) if d else "?",
           wrong.group(1) if wrong else "?", wrong.group(2) if wrong else "?", wrong.group(3) if wrong else "?",
           field(queue, "pending"), field(queue, "full_packet"), field(queue, "not_built"),
           field(queue, "landing_assertion"),
           field(two_h, "pin_packets_2h"), field(two_h, "cards_dispatched_2h"), field(two_h, "returns_received_2h"),
           field(pins, "unbound_pin_missing"), field(pins, "unbound_pin_wrong"),
           field(acc, "unrecorded"), field(acc, "accepted-pending-landing"), field(acc, "landed"),
           field(acc, "derived-not-verified"), field(acc, "unjudgeable"), field(acc, "nothing-to-land"),
           field(acc, "no-ledger"), field(acc, "unmeasurable-here"), field(acc, "pending-measurement")))
    undispatched = cut_undispatched()
    numbers += (" cards_with_no_dispatch_time %d ledger=bridge (packet directories whose card carries no dispatch time "
                "on any row of docs/DISPATCH.tsv. It reads the dispatch column, not the tree: a card sent and landed "
                "through some other path still reads as unsent here, and this count was wrong that way once today. The "
                "lab keeps its own list of unsent cards and the two are not added)" % len(undispatched))
    cut = field(queue, "pending")
    if cut == "0":
        numbers += " Cut carried zero cards: the queue holds no un-cut row."

    entry = "\nround %d | %s +03 | desk seat (croupier) | **%s**\n\n%s\n" % (n, stamp, headline, numbers)
    if a.note.strip():
        entry += "\n%s\n" % a.note.strip()
    if a.dry_run:
        print(entry)
        return 0
    LOG.write_text(text.rstrip("\n") + "\n" + entry, encoding="utf-8")
    print("ROUND_LOG_WRITTEN round=%d file=%s base=%s" % (n, LOG.relative_to(ROOT), a.base))
    return 0


if __name__ == "__main__":
    sys.exit(main())
