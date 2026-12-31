#!/usr/bin/env python3
"""An archive that goes to another seat is stripped of credentials AT CUT TIME, and the cutter says so.

Measured 2026-12-31: a shallow clone tarred for the rig seat carried a live GitHub token inside `.git/config` -
`remote.origin.url` was `https://x-access-token:<token>@github.com/...`. The archive was cut, sent, and the token
travelled with it. Nothing in this repo would have caught it: the product-source gate reads content, not git plumbing.

The rule this tool makes mechanical: whoever cuts the archive both strips the credentials AND proves the strip. Cleaning
is not a promise, it is a measurement - the tool greps its own output and refuses (rc 1) if a token survives anywhere in
the bytes it produced.

What it looks at, because `.git/config` is only the obvious one:
  .git/config, .git/modules/*/config, .git/worktrees/*/config   - url lines with userinfo, and url.*.insteadOf blocks
  .git-credentials, .git-credentials-*                          - removed outright
  every other text file under .git/                             - any surviving token is a refusal

Usage:
  strip-archive-credentials.py --dir DIR                  clean DIR in place, then measure it
  strip-archive-credentials.py --tar IN.tar.gz --out OUT.tar.gz
                                                          unpack, clean, repack to OUT, then measure OUT
Exit 0 clean, 1 a token survived (the line names the file), 2 nothing to read.
"""
from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile

# What a credential looks like in git plumbing. Deliberately broad on the token shapes and narrow on prose: a line that
# merely says "token" is not a credential, and a detector that reds on the word would teach people to stop writing it.
USERINFO = re.compile(r'(url\s*=\s*https?://)[^/\s@]+@', re.I)
TOKEN = re.compile(r'(x-access-token:[^@\s]+@|gh[a-z]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|'
                   r'glpat-[A-Za-z0-9_-]{16,})')
INSTEADOF = re.compile(r'^\s*insteadOf\s*=.*$', re.I | re.M)


def config_files(root):
    out = []
    for base, dirs, files in os.walk(os.path.join(root, '.git')):
        for f in files:
            if f == 'config' or f == '.git-credentials' or f.startswith('.git-credentials'):
                out.append(os.path.join(base, f))
    for name in ('.git-credentials', '.git-credentials-'):
        p = os.path.join(root, name)
        if os.path.isfile(p):
            out.append(p)
    return sorted(set(out))


def clean(root):
    scanned = cleaned = removed = 0
    for path in config_files(root):
        scanned += 1
        rel = os.path.relpath(path, root)
        if os.path.basename(path).startswith('.git-credentials'):
            os.remove(path)
            removed += 1
            print('STRIP_REMOVED %s - a credentials file has no business in an archive' % rel)
            continue
        text = open(path, encoding='utf-8', errors='replace').read()
        new = USERINFO.sub(r'\1', text)
        new = INSTEADOF.sub('', new)
        if new != text:
            open(path, 'w', encoding='utf-8').write(new)
            cleaned += 1
            print('STRIP_CLEANED %s - userinfo and/or insteadOf removed' % rel)
    return scanned, cleaned, removed


def tokens_in(path):
    """Every token-shaped string left in the tree, with the file it is in. A binary is searched as bytes."""
    hits = []
    for base, dirs, files in os.walk(path):
        for f in files:
            p = os.path.join(base, f)
            try:
                with open(p, 'rb') as fh:
                    blob = fh.read()
            except OSError:
                continue
            for m in TOKEN.finditer(blob.decode('utf-8', 'replace')):
                hits.append((os.path.relpath(p, path), m.group(0)[:12] + '...'))
    return hits


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument('--dir')
    ap.add_argument('--tar')
    ap.add_argument('--out')
    a = ap.parse_args(argv[1:])
    if not a.dir and not a.tar:
        print('STRIP_NO_INPUT give --dir DIR or --tar IN.tar.gz')
        return 2

    if a.dir:
        root, target = a.dir, a.dir
    else:
        if not a.out:
            print('STRIP_NO_OUT --tar needs --out: the input archive is never overwritten, so a cut that went wrong '
                  'still exists to be looked at')
            return 2
        tmp = tempfile.mkdtemp(prefix='strip-')
        try:
            with tarfile.open(a.tar, 'r:*') as t:
                t.extractall(tmp)
            entries = [e for e in os.listdir(tmp)]
            base = os.path.join(tmp, entries[0]) if len(entries) == 1 and os.path.isdir(os.path.join(tmp, entries[0])) else tmp
            clean(base)
            with tarfile.open(a.out, 'w:gz') as t:
                for name in os.listdir(base):
                    t.add(os.path.join(base, name), arcname=name)
            root, target = base, a.out
        finally:
            shutil.rmtree(tmp, ignore_errors=True)

    scanned, cleaned, removed = clean(root) if a.dir else (0, 0, 0)
    hits = tokens_in(root)
    if a.tar:
        # measure the bytes that will actually travel, not the directory they came from
        tmp2 = tempfile.mkdtemp(prefix='stripchk-')
        try:
            with tarfile.open(target, 'r:*') as t:
                t.extractall(tmp2)
            hits = tokens_in(tmp2)
        finally:
            shutil.rmtree(tmp2, ignore_errors=True)
    print('STRIP_CREDENTIALS files=%d cleaned=%d removed=%d tokens_left=%d target=%s'
          % (scanned, cleaned, removed, len(hits), target))
    if hits:
        for rel, tok in hits[:10]:
            print('STRIP_RED %s still carries a token-shaped string (%s)' % (rel, tok))
        print('STRIP_VERDICT red - this archive must not leave this box')
        return 1
    print('STRIP_VERDICT clean - the bytes that would travel were searched and carry no token')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
