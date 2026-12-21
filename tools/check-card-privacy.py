#!/usr/bin/env python3
"""A card carries synthetic data, never the owner's real media, paths or session identities."""
import argparse
import os
import re
import subprocess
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

def changed_card_files():
    """The card text of every packet this working tree adds or changes, and nothing else.

    The whole packets/ tree carries findings on cards that are already on the bridge, and rule 100.4 keeps their
    text, so a whole-tree run would be red forever and teach the desk to read past it. A cut gate reads the
    packets the cut touches: the working tree against HEAD, the branch against origin/main, and the untracked
    set. A changed path with no SPEC.md or TASK.md above it contributes nothing; an empty result is a broken
    measurement rather than a clean cut (rule 129), and the caller turns that into a red.
    """
    paths = set()
    for args in (['git', 'diff', 'HEAD', '--name-only', '--diff-filter=ACMR', '--', 'packets/'],
                 ['git', 'diff', 'origin/main...HEAD', '--name-only', '--diff-filter=ACMR', '--', 'packets/'],
                 ['git', 'ls-files', '--others', '--exclude-standard', '--', 'packets/']):
        p = subprocess.run(args, capture_output=True, text=True)
        if p.returncode != 0:
            if 'origin/main...HEAD' in args:
                continue  # no remote to compare with is not a broken measurement; the other two still ran
            return None
        paths.update(x for x in p.stdout.splitlines() if x)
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
                    help='the card text of the packets this working tree adds or changes')
    ap.add_argument('--quiet', action='store_true')
    a = ap.parse_args()
    if a.changed and a.paths:
        ap.error('give paths or --changed, not both')
    if not a.changed and not a.paths:
        ap.error('give card-text paths, or --changed')
    files = []
    if a.changed:
        found = changed_card_files()
        if found is None:
            print('CARD_PRIVACY_NO_INPUT git could not list the working tree')
            return 1
        files = found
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
                print('%s:%d: %s: %s' % (f, n, kind, text))
    print('CARD_PRIVACY files=%d findings=%d' % (len(files), bad))
    return 1 if bad else 0

if __name__ == '__main__':
    sys.exit(main())
