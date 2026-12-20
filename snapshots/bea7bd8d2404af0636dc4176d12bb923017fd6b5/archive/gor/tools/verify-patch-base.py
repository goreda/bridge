#!/usr/bin/env python3
"""Check a patch's pre-image against the tree it is about to be applied to.

A patch carries the blob id it was cut against (`index fabf2ba..080af98`). If that id is not the
blob the target ref holds, the patch was cut against different bytes: `git apply` may still succeed
on matching context and then ship a change nobody reviewed against this tree. Three re-cuts on
2026-12-11 came from exactly that, so this refuses instead of applying.

A patch cut in a subdirectory names its files relative to that directory (`a/photon.lua` while the
tree holds `Resources/vendor/mpv/scripts/photon.lua`). A path that is absent as written but matches
exactly one ref path by suffix is mapped, and the mapping is printed, because that is the near miss
a reader has to see.

Usage:
    verify-patch-base.py --patch FILE --repo DIR [--ref REF]

Exit 0 when every file in the patch matches the ref blob it was cut against, 1 otherwise.
"""
import argparse
import re
import subprocess
import sys
from pathlib import Path

DIFF = re.compile(r'^diff --git a/(?P<path>.+?) b/(?P<target>.+?)$')
INDEX = re.compile(r'^index (?P<pre>[0-9a-f]{7,40})\.\.(?P<post>[0-9a-f]{7,40})(?: (?P<mode>\d+))?$')


def git(repo, *args):
    result = subprocess.run(['git', '-C', str(repo), *args], capture_output=True, text=True)
    return result.returncode, result.stdout.strip(), result.stderr.strip()


def parse(patch):
    """[(path, pre_blob or None for a new file)] in patch order."""
    entries = []
    current = None
    for line in Path(patch).read_text().splitlines():
        match = DIFF.match(line)
        if match:
            current = {'path': match.group('path'), 'pre': None, 'new': False}
            entries.append(current)
            continue
        if current is None:
            continue
        if line.startswith('new file mode'):
            current['new'] = True
            continue
        match = INDEX.match(line)
        if match:
            current['pre'] = match.group('pre')
    return [(entry['path'], None if entry['new'] else entry['pre']) for entry in entries]


def resolve(repo, ref, path):
    """(ref_path, blob or None, mapped) - suffix mapping only when it is unambiguous."""
    code, _, _ = git(repo, 'cat-file', '-e', '%s:%s' % (ref, path))
    if code == 0:
        _, blob, _ = git(repo, 'rev-parse', '%s:%s' % (ref, path))
        return path, blob, False
    code, listing, _ = git(repo, 'ls-tree', '-r', '--name-only', ref)
    if code != 0:
        return path, None, False
    hits = [candidate for candidate in listing.splitlines() if candidate.endswith('/' + path)]
    if len(hits) == 1:
        _, blob, _ = git(repo, 'rev-parse', '%s:%s' % (ref, hits[0]))
        return hits[0], blob, True
    return path, None, False


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--patch', required=True)
    parser.add_argument('--repo', required=True)
    parser.add_argument('--ref', default='HEAD')
    args = parser.parse_args(argv[1:])

    entries = parse(args.patch)
    if not entries:
        print('patch base: no file entries in ' + args.patch, file=sys.stderr)
        return 1
    problems = []
    checked = 0
    for path, pre in entries:
        ref_path, blob, mapped = resolve(args.repo, args.ref, path)
        if blob is None:
            problems.append('patch path not in %s: %s' % (args.ref, path))
            continue
        if mapped:
            print('patch base: mapped %s -> %s (the patch was cut in a subdirectory)' % (path, ref_path))
        if pre is None:
            print('patch base: %s is a new file in the patch; nothing to compare' % ref_path)
            continue
        checked += 1
        if not blob.startswith(pre):
            problems.append('patch base mismatch: %s: patch expects %s, %s holds %s'
                            % (ref_path, pre, args.ref, blob[:len(pre)]))
    if problems:
        for problem in problems:
            print('PRE-PUSH BLOCKED: ' + problem, file=sys.stderr)
        return 1
    print('patch base PASS %d file(s) against %s' % (checked, args.ref))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
