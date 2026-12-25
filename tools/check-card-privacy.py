#!/usr/bin/env python3
"""A card carries synthetic data, never the owner's real media, paths or session identities."""
import argparse
import os
import re
import subprocess
import sys as _sys

_sys.path.insert(0, str(__import__('pathlib').Path(__file__).resolve().parent))
import gatebase  # noqa: E402
import sys

# A packet's card text: cards cut from 2026-12-20 carry SPEC.md, the older ones TASK.md. A packet that carries
# both is read once, by SPEC.md, so the same claim is never counted twice (the same rule check-placed.py uses).
CARD_TEXT = ('SPEC.md', 'TASK.md')

PATTERNS = [
    ('HOME_PATH', re.compile(r'/Users/')),
    ('SESSION_ID', re.compile(r'\b\d{8}-\d{6}(?:-[0-9a-z]{2,})?\b')),
    ('SESSION_FIELD', re.compile(r'\bplayer=\d{8}-')),
    ('MEDIA_TAG', re.compile(r'\b(?:1080p|2160p|720p|480p|WEB-DL|WEBRip|BluRay|BDRip|AMZN|DD_?5[._]1)\b')),
    ('MEDIA_FILE', re.compile(r'\.(?:mp4|mkv|mov|m4v|avi|srt|vtt|ass)\b', re.I)),
]

# What a cut writes. A round that only touches tools/, docs/ or the desk ledgers is not cutting anything, so there is
# no card to look for, and a red there is a red about nothing (2026-12-21, after a tools-only push set turned precut
# red). A pending change on one of these paths is a cut in the making, and rule 129 applies to it.
CUT_PATH_PREFIXES = ('packets/', 'deliveries/', 'archive/gor')


def is_cut_path(path):
    return path.startswith(CUT_PATH_PREFIXES)


def pending_changes(base=None):
    """Every path this working tree adds or changes: against HEAD, against origin/main, and untracked.

    A cut is a change that is waiting to land, so this is the set the cut gate starts from, before is_cut_path()
    narrows it to the paths a cut actually writes. None means git could not list them, which is a broken
    measurement rather than an empty tree.
    """
    paths = set()
    for args in (['git', 'diff', 'HEAD', '--name-only', '--diff-filter=ACMR'],
                 ['git', 'diff', gatebase.range_args(base) if base else 'origin/main...HEAD',
                  '--name-only', '--diff-filter=ACMR'],
                 ['git', 'ls-files', '--others', '--exclude-standard']):
        p = subprocess.run(args, capture_output=True, text=True)
        if p.returncode != 0:
            # 2026-12-25 (main): the base read used to `continue` here, so a clone that could not resolve the base
            # reported CARD_PRIVACY_NO_CUT_PENDING 0 and exited 0 over a cut it never looked at. The base read now
            # raises; the two working-tree reads keep their own handling because they do not need a base.
            if '--diff-filter=ACMR' in args and 'HEAD' not in args:
                raise gatebase.BaseUnresolved("git %s failed: %s" % (" ".join(args), (p.stderr or "").strip()[:200]))
            return None
        paths.update(x for x in p.stdout.splitlines() if x)
    return sorted(paths)


def card_files_for(paths):
    """The card text of the packets those paths belong to.

    The whole packets/ tree carries findings on cards that are already on the bridge, and rule 100.4 keeps their
    text, so a whole-tree run would be red forever and teach the desk to read past it. A path with no SPEC.md or
    TASK.md above it contributes nothing.
    """
    files = set()
    for path in paths:
        d = os.path.dirname(path)
        while d and d != 'packets':
            found = [n for n in CARD_TEXT if os.path.exists(os.path.join(d, n))]
            if found:
                files.add(os.path.join(d, found[0]))
                break
            d = os.path.dirname(d)
    return sorted(files)


def scan(path):
    out = []
    with open(path, encoding='utf-8') as f:
        for n, line in enumerate(f, 1):
            for kind, rx in PATTERNS:
                if rx.search(line):
                    out.append((n, kind, line.strip()[:120]))
                    break
    return out

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('paths', nargs='*', help='card-text files, or directories to search for SPEC.md or TASK.md')
    ap.add_argument('--changed', action='store_true',
                    help='the card text of the packets this working tree adds or changes; nothing pending is no cut')
    ap.add_argument('--quiet', action='store_true')
    a = ap.parse_args()
    if a.changed and a.paths:
        ap.error('give paths or --changed, not both')
    if not a.changed and not a.paths:
        ap.error('give card-text paths, or --changed')
    files = []
    if a.changed:
        # Three states, because precut runs on every round and not only on a cut:
        #   nothing pending, or nothing on a cut path -> no cut is being made, and a red here would train the desk to
        #                                                ignore red; a tools/ or docs/ change cuts nothing
        #   a cut path pending, no card text          -> a cut that forgot its card: the state rule 129 is about
        #   a cut path pending, with card text        -> the normal scan below
        try:
            pending = pending_changes(gatebase.resolve())
        except gatebase.BaseUnresolved as exc:
            return gatebase.refuse("check-card-privacy.py", exc)
        if pending is None:
            print('CARD_PRIVACY_NO_INPUT git could not list the working tree')
            return 1
        cut = [p for p in pending if is_cut_path(p)]
        if not cut:
            print('CARD_PRIVACY_NO_CUT_PENDING %d pending change(s), none on a cut path (%s), so no card text to read'
                  % (len(pending), ', '.join(CUT_PATH_PREFIXES)))
            return 0
        files = card_files_for(cut)
        if not files:
            print('CARD_PRIVACY_NO_INPUT %d pending cut change(s) and no SPEC.md or TASK.md under packets/' % len(cut))
            return 1
    for p in a.paths:
        if os.path.isdir(p):
            for root, _dirs, names in os.walk(p):
                for name in CARD_TEXT:
                    if name in names:
                        files.append(os.path.join(root, name))
                        break
        else:
            files.append(p)
    files.sort()
    if not files:
        # Zero card-text files is a broken measurement, not a clean packet (rule 129).
        where = 'the packets this working tree changes' if a.changed else ' '.join(a.paths)
        print('CARD_PRIVACY_NO_INPUT no SPEC.md or TASK.md under %s' % where)
        return 1
    bad = 0
    for f in files:
        for n, kind, text in scan(f):
            bad += 1
            if not a.quiet:
                # The finding is located, not quoted. A gate whose job is to find a private value in card text must not put
                # that value in a diagnostic: a diagnostic is a log, a log is a file, and this gate runs where the tree and the
                # log may not have the same audience. File and line open the finding; the value stays where it was found.
                print('%s:%d: %s: <redacted %d chars>' % (f, n, kind, len(text)))
    print('CARD_PRIVACY files=%d findings=%d' % (len(files), bad))
    return 1 if bad else 0

if __name__ == '__main__':
    sys.exit(main())
