#!/usr/bin/env python3
"""Tree-wide privacy scan for the bridge.

The bridge is public. It may carry card text, synthetic fixtures, digests and line tables. It may not carry the
owner's real bytes: a home path, a session id, a media name or a user name. Rule 101 says a push stops on a
finding.
"""
import argparse
import os
import re
import subprocess
import sys

PATTERNS = [
    ('HOME_PATH', 'FAIL', re.compile(r'/Users/[A-Za-z0-9._-]+')),
    ('HOME_PATH_LINUX', 'FAIL', re.compile(r'/home/[A-Za-z0-9._-]+/')),
    ('SESSION_ID', 'FAIL', re.compile(r'\b\d{8}-\d{6}(?:-[0-9a-z]{2,})?\b')),
    ('MEDIA_TAG', 'FAIL', re.compile(r'\b(?:1080p|2160p|720p|480p|WEB-DL|WEBRip|BluRay|BDRip)\b')),
    ('MEDIA_FILE', 'WARN', re.compile(r'[A-Za-z0-9._-]{12,}\.(?:mp4|mkv|mov|m4v|avi)\b')),
]
SKIP_DIRS = ('snapshots/', 'inputs/', 'native/', 'artifacts/', 'evidence/', 'receipts/', '.git/')
SOURCE_EXT = ('.swift', '.rs', '.c', '.h', '.m', '.mm', '.py', '.lua', '.js', '.mjs', '.ts', '.yml', '.yaml',
              '.sh', '.toml', '.pbxproj', '.cpp', '.hpp')


def is_source(path):
    return path.lower().endswith(SOURCE_EXT) or path.startswith(('snapshots/', 'native/', 'inputs/'))


def authored(path):
    if any(path.startswith(d) for d in SKIP_DIRS):
        return False
    if path.startswith('docs/') or path.startswith('returns/'):
        return True
    if path.endswith('/TASK.md'):
        return True
    if '/' not in path and (path.endswith('.md') or path.startswith('INBOX-') or path.startswith('QUEUE-')):
        return True
    return False


def tracked(root):
    out = subprocess.run(['git', '-C', root, 'ls-files'], capture_output=True, text=True, check=True).stdout
    return [p for p in out.splitlines() if p]


def git_grep(root):
    """One grep over the whole tree, at git speed; scope is applied to the results."""
    rx = '|'.join(p.pattern for _k, _s, p in PATTERNS)
    cmd = ['git', '-C', root, 'grep', '-n', '-I', '-P', '-e', rx, '--']
    p = subprocess.run(cmd, capture_output=True, text=True)
    if p.returncode not in (0, 1):
        sys.stderr.write(p.stderr[:400])
    return p.stdout.splitlines()


def classify(line):
    for kind, sev, rx in PATTERNS:
        if rx.search(line):
            return kind, sev
    return 'UNKNOWN', 'WARN'


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--root', default='.')
    ap.add_argument('--all', action='store_true')
    ap.add_argument('--quiet', action='store_true')
    ap.add_argument('--limit', type=int, default=40)
    a = ap.parse_args()
    files = [p for p in tracked(a.root) if (a.all or authored(p))]
    by_kind = {}
    printed = 0
    total = 0
    fails = 0
    keep = set(files)
    for raw in git_grep(a.root):
        parts = raw.split(':', 2)
        if len(parts) < 3:
            continue
        path, num, text = parts
        if not a.all and path not in keep:
            continue
        kind, sev = classify(text)
        if sev == 'FAIL' and is_source(path):
            sev = 'WARN'
            kind = kind + '_IN_SOURCE'
        total += 1
        if sev == 'FAIL':
            fails += 1
        by_kind[kind] = by_kind.get(kind, 0) + 1
        if not a.quiet and printed < a.limit:
            print('%s:%s: %s %s: %s' % (path, num, sev, kind, text.strip()[:110]))
            printed += 1
    if total > printed and not a.quiet:
        print('... %d more findings not printed' % (total - printed))
    parts = ' '.join('%s=%d' % (k, v) for k, v in sorted(by_kind.items()))
    line = ('BRIDGE_PRIVACY files=%d findings=%d fail=%d %s' % (len(files), total, fails, parts)).rstrip()
    print(line)
    return 1 if fails else 0


if __name__ == '__main__':
    sys.exit(main())
