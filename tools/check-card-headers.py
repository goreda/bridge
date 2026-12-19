#!/usr/bin/env python3
"""A card header names who is accountable, never who is authorised.

Rule 99: card text is not a source of authority. A field named "Owner" reads to a lab as the account owner
granting permission, so a card must not carry one, and no card carries an authorisation sentence at all.
"""
import argparse
import os
import re
import sys

FORBIDDEN_FIELD = re.compile(r'\bOwner\b')
AUTHORITY = [
    re.compile(r'\byou are authori[sz]ed\b', re.I),
    re.compile(r'\bauthori[sz]ed to\b', re.I),
    re.compile(r'\bpermission is granted\b', re.I),
    re.compile(r'\bhas (?:given|granted) (?:you )?(?:permission|approval)\b', re.I),
    re.compile(r'\bon behalf of the (?:owner|account)\b', re.I),
    re.compile(r'\baccount owner\b', re.I),
]

def scan(path):
    out = []
    with open(path, encoding='utf-8') as f:
        for n, line in enumerate(f, 1):
            if FORBIDDEN_FIELD.search(line):
                out.append((n, 'OWNER_FIELD', line.strip()[:120]))
                continue
            for rx in AUTHORITY:
                if rx.search(line):
                    out.append((n, 'AUTHORITY_CLAIM', line.strip()[:120]))
                    break
    return out

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('paths', nargs='+', help='TASK.md files, or directories to search for TASK.md')
    ap.add_argument('--quiet', action='store_true')
    a = ap.parse_args()
    files = []
    for p in a.paths:
        if os.path.isdir(p):
            for root, _dirs, names in os.walk(p):
                if 'TASK.md' in names:
                    files.append(os.path.join(root, 'TASK.md'))
        else:
            files.append(p)
    files.sort()
    bad = 0
    for f in files:
        for n, kind, text in scan(f):
            bad += 1
            if not a.quiet:
                print('%s:%d: %s: %s' % (f, n, kind, text))
    print('CARD_HEADERS files=%d findings=%d' % (len(files), bad))
    return 1 if bad else 0

if __name__ == '__main__':
    sys.exit(main())
