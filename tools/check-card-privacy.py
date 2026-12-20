#!/usr/bin/env python3
"""A card carries synthetic data, never the owner's real media, paths or session identities."""
import argparse
import os
import re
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
    ap.add_argument('paths', nargs='+', help='card-text files, or directories to search for SPEC.md or TASK.md')
    ap.add_argument('--quiet', action='store_true')
    a = ap.parse_args()
    files = []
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
        print('CARD_PRIVACY_NO_INPUT no SPEC.md or TASK.md under %s' % ' '.join(a.paths))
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
