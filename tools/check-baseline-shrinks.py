#!/usr/bin/env python3
"""A baseline may only shrink, and that sentence needs a tooth.

Every gate in this tree carries a baseline: the debt it inherited, which may fall and may not rise. Until now "may only
shrink" was a sentence in each header and nothing refused a violation, which is the defect this desk spent 2026-12-28
on - a record that states a rule without anything that can refuse the breaking of it. A packet author who can edit a
baseline can put a deleted allowance back by hand: add a name, and the packet is admitted.

This checks the direction of the change, not the content: a line ADDED to a baseline is refused, a line REMOVED is the
desired direction and passes, and a rewrite that changes a line is both at once and is refused for the added half.

Usage: tools/check-baseline-shrinks.py [--base REF] <baseline file> [<baseline file> ...]
"""
import subprocess
import sys

BASE = 'origin/main'


def git(*a):
    return subprocess.run(['git'] + list(a), capture_output=True, text=True)


def lines_at(path, ref):
    r = git('show', '%s:%s' % (ref, path))
    if r.returncode != 0:
        return None
    return [l.rstrip('\n') for l in r.stdout.split('\n') if l.strip() and not l.startswith('#')]


def main():
    args = sys.argv[1:]
    base = BASE
    if '--base' in args:
        i = args.index('--base')
        base = args[i + 1]
        args = args[:i] + args[i + 2:]
    if not args:
        print('BASELINE_SHRINK_NO_INPUT no baseline named, so nothing was judged')
        return 2
    r = git('rev-parse', '--verify', '%s^{commit}' % base)
    if r.returncode != 0:
        print('BASELINE_SHRINK_NOT_RUN base %s does not resolve here, so the direction cannot be measured' % base)
        return 2
    bad = 0
    for path in args:
        before = lines_at(path, base)
        if before is None:
            print('BASELINE_SHRINK_SKIPPED %s is not in %s, so this is a new baseline and has nothing to shrink' % (path, base))
            continue
        try:
            after = [l.rstrip('\n') for l in open(path, encoding='utf-8') if l.strip() and not l.startswith('#')]
        except OSError:
            print('BASELINE_SHRINK_MISSING %s is in %s and not in the tree' % (path, base))
            bad += 1
            continue
        added = [l for l in after if l not in set(before)]
        removed = [l for l in before if l not in set(after)]
        print('BASELINE_SHRINK %s added=%d removed=%d' % (path, len(added), len(removed)))
        for l in added[:20]:
            print('%s BASELINE_ADDED %s - a baseline may only shrink; the entry was not there at %s' % (path, l, base))
        if added:
            bad += len(added)
    print('BASELINE_SHRINK_%s added_total=%d' % ('OK' if not bad else 'RED', bad))
    return 0 if not bad else 1


if __name__ == '__main__':
    sys.exit(main())
