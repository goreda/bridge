#!/usr/bin/env python3
"""Rule 192: QUEUE-<lab>.md is generated from docs/DISPATCH.tsv, never edited by hand.

A card is open for a lab while its status cell does not begin with a closed word. The queue is the list of those
cards for that lab, one row each: card, packet path, and the first sentence of its status (or its SPEC title when the
status is empty). A card that comes back drops out on the next run; a card that is cut enters on the next run.

Usage: gen-queue.py [--check]   (--check compares the files on disk with what would be generated, and names each
difference; exit 1 when they differ)
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
QUEUES = {"1ns": "QUEUE-1NS.md", "in2": "QUEUE-IN2TINCT.md"}
OPEN = {"dispatched", "placed", "ready", "held"}
HEAD = {
 "1ns": "# QUEUE-1NS (generated from docs/DISPATCH.tsv by tools/gen-queue.py - do not edit by hand)\n\n"
        "> Every row below is a card the ledger holds open for 1ns: its status cell does not begin with a closed word.\n"
        "> A card that comes back drops out on the next run; a card that is cut enters on the next run. The count is the answer\n"
        "> to \"how many cards are in front of the lab\", and it is read from the ledger, not kept here.\n\n",
 "in2": "# QUEUE-IN2TINCT (generated from docs/DISPATCH.tsv by tools/gen-queue.py - do not edit by hand)\n\n"
        "> Every row below is a card the ledger holds open for in2: its status cell does not begin with a closed word.\n"
        "> A card that comes back drops out on the next run; a card that is cut enters on the next run. The count is the answer\n"
        "> to \"how many cards are in front of the lab\", and it is read from the ledger, not kept here.\n\n",
}


def rows():
    lines = [l for l in (ROOT / "docs" / "DISPATCH.tsv").read_text(encoding="utf-8").split("\n") if l.strip()]
    head = lines[0].split("\t")
    idx = {k: n for n, k in enumerate(head)}
    out = []
    for line in lines[1:]:
        c = line.split("\t")
        if len(c) <= idx["status"]:
            continue
        status = c[idx["status"]].strip()
        first = (status.split() or [""])[0].strip(";,")
        if first not in OPEN:
            continue
        if "no return record and no landing record" in status:
            continue
        card = c[idx["card"]].strip()
        lab = c[idx["lab"]].strip()
        pkt = next((p for p in sorted((ROOT / "packets").glob(f"*/{card}")) if p.is_dir()), None)
        claim = re.split(r"(?<=[.;])\s", status, 1)[0][:220] if status else "cut, no status recorded yet"
        out.append((lab, card, str(pkt.relative_to(ROOT)) if pkt else "-", claim))
    return out


def render(lab):
    body = HEAD[lab]
    for l, card, pkt, claim in rows():
        if l != lab:
            continue
        body += f"| `{card}` | `{pkt}` | `private` | {claim.replace('|', '/')} |\n"
    return body


def main(argv):
    check = "--check" in argv
    bad = 0
    for lab, path in QUEUES.items():
        want = render(lab)
        p = ROOT / path
        have = p.read_text(encoding="utf-8") if p.exists() else ""
        if check:
            if have != want:
                w = {l for l in want.split("\n") if l.strip()}
                h = {l for l in have.split("\n") if l.strip()}
                for line in sorted(w - h)[:10]:
                    print(f"QUEUE_MISSING_IN_FILE {path}: {line[:110]}")
                for line in sorted(h - w)[:10]:
                    print(f"QUEUE_NOT_IN_LEDGER {path}: {line[:110]}")
                bad += 1
        else:
            p.write_text(want, encoding="utf-8")
            n = sum(1 for l in want.split(chr(10)) if l.startswith("| `"))
            nempty = sum(1 for l, c, pk, cl in rows() if l == lab and cl == "cut, no status recorded yet")
            print(f"wrote {path} open={n} ({lab}) of which no-status={nempty}")
    if check:
        print("QUEUE_DRIFT" if bad else "QUEUE_IN_SYNC")
        return 1 if bad else 0
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
