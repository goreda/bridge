#!/usr/bin/env python3
"""A cleanup may not delete a packet that carries an open card.

Why (main, 2026-12-26): two cards lost their packet records to a cleanup, and with them the only thing that could say
what they asked. The cards were not closed - they became unjudgeable, which is worse than either, because a closed
card is a decision and an unjudgeable one is a hole. The cleanup looked at product bytes; nobody looked at the cards.

This is the check that would have stopped it: given a commit that deletes paths under packets/, every deleted packet
directory is resolved to its card, and a card whose row is still open makes the run red. A card that is closed -
landed, retired, withdrawn, superseded, not-a-card, void, unjudgeable already recorded - does not.

Usage: tools/check-cleanup-open-cards.py [--commit REV] [--path packets/...]
Exit: 0 = no open card's packet is deleted, 1 = one is, 2 = the diff could not be read.
"""
import csv
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
CLOSED = {'landed', 'retired', 'withdrawn', 'superseded', 'not-a-card', 'void', 'not-landed',
          # 2026-12-29: a packet that never became runnable is not open work waiting on a cleanup.
          'invalid-packet'}


def dispatch():
    with open(ROOT / 'docs/DISPATCH.tsv', encoding='utf-8') as fh:
        out = {}
        for r in csv.DictReader(fh, delimiter='\t'):
            card = (r.get('card') or '').strip()
            if card:
                out.setdefault(card, []).append(r)
    return out


def deleted_packets(commit):
    diff = subprocess.run(['git', 'show', '--diff-filter=D', '--name-only', '--format=', commit],
                          cwd=str(ROOT), capture_output=True, text=True)
    if diff.returncode != 0:
        print('CLEANUP_DIFF_UNREADABLE %s: %s' % (commit, (diff.stderr or '').strip()[:160]))
        return None
    # A packet is deleted when its CARD is deleted, not when a payload file is. The 2026-12-25 cleanup removed
    # payload and left the cards standing; counting every deleted file as a deleted packet made that commit look like
    # it had destroyed 371 packets, which is the same over-count as a gate that reports on the wrong set.
    dirs = set()
    for p in diff.stdout.split('\n'):
        if not p.startswith('packets/'):
            continue
        parts = p.split('/')
        if len(parts) >= 4 and parts[3] in ('TASK.md', 'SPEC.md'):
            dirs.add('/'.join(parts[:3]))
    return dirs


def main(argv):
    commit = argv[argv.index('--commit') + 1] if '--commit' in argv else 'HEAD'
    only = argv[argv.index('--path') + 1] if '--path' in argv else None
    dirs = deleted_packets(commit)
    if dirs is None:
        return 2
    if only:
        dirs = {d for d in dirs if d == only}
    rows = dispatch()
    bad = checked = 0
    for d in sorted(dirs):
        card = d.rsplit('/', 1)[-1]
        entry = rows.get(card, [])
        checked += 1
        if not entry:
            print('CLEANUP_NO_ROW %s: a packet is deleted and no row names the card, so its state cannot be read' % card)
            bad += 1
            continue
        live = [r for r in entry if (r.get('status') or '').strip() not in CLOSED
                and (r.get('acceptance') or '').strip() != 'unjudgeable']
        if live:
            print('CLEANUP_OPEN_CARD %s (%s): the packet is deleted and the card is still open - status=%r'
                  % (card, d, live[0].get('status')))
            bad += 1
    print('CLEANUP_OPEN_CARDS commit=%s deleted_packets=%d checked=%d open=%d' % (commit[:9], len(dirs), checked, bad))
    if bad:
        print('CLEANUP_RED open=%d' % bad)
        return 1
    print('CLEANUP_OK open=0')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
