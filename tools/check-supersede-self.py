#!/usr/bin/env python3
"""Refuse a ledger row that names its own packet as the thing it superseded.

`superseded_packet_commit` says which packet this row replaced. A row whose two pin columns hold the same commit says
"this packet replaced itself", which is not a fact about the tree - it is a write that lost the value it meant to
keep. Four rows carry it from before this check existed (2026-12-27); they stay as the evidence that the field could
point at itself, and they are listed in tools/supersede-self-known-bad.tsv. That list may not grow: a new self
reference is a named refusal, not a new line in an exception file.
"""
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
KNOWN = pathlib.Path(__file__).resolve().parent / 'supersede-self-known-bad.tsv'


def known_bad():
    rows = set()
    if KNOWN.exists():
        for line in KNOWN.read_text(encoding='utf-8').splitlines():
            if line and not line.startswith('#'):
                parts = line.split('\t')
                if len(parts) >= 2:
                    rows.add((parts[0], parts[1]))
    return rows


def main():
    out = subprocess.run(['git', '-C', str(ROOT), 'show', 'HEAD:docs/DISPATCH.tsv'],
                         capture_output=True, text=True)
    if out.returncode != 0:
        print('SUPERSEDE_SELF_NO_INPUT git could not read docs/DISPATCH.tsv at HEAD: %s'
              % out.stderr.strip()[:160])
        return 1
    lines = out.stdout.splitlines()
    hdr = lines[0].split('\t')
    for col in ('card', 'dispatched_at', 'packet_commit', 'superseded_packet_commit'):
        if col not in hdr:
            print('SUPERSEDE_SELF_NO_INPUT the ledger has no %s column' % col)
            return 1
    i_card, i_when = hdr.index('card'), hdr.index('dispatched_at')
    i_pkt, i_sup = hdr.index('packet_commit'), hdr.index('superseded_packet_commit')
    bad = known_bad()
    found = new = 0
    for line in lines[1:]:
        p = line.split('\t')
        if len(p) <= max(i_pkt, i_sup):
            continue
        pkt, sup = p[i_pkt].strip(), p[i_sup].strip()
        if not sup or sup != pkt:
            continue
        found += 1
        key = (p[i_card], p[i_when])
        if key in bad:
            continue
        new += 1
        print('SUPERSEDE_SELF %s dispatched %s: superseded_packet_commit equals packet_commit (%s) - the field names '
              'the packet this row replaced, and a row cannot replace itself' % (p[i_card], p[i_when], pkt[:9]))
    print('SUPERSEDE_SELF_KNOWN_BAD rows=%d known=%d new=%d' % (found, len(bad), new))
    # 2026-12-31 (main): the last line is the verdict, and the word in it is the condition the exit reads.
    if new:
        print('SUPERSEDE_SELF_RED rows=%d known=%d new=%d - a row names its own packet as the one it superseded'
              % (found, len(bad), new))
        return 1
    print('SUPERSEDE_SELF_OK rows=%d known=%d new=0' % (found, len(bad)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
