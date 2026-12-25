#!/usr/bin/env python3
"""A card's patch carries the change, not the private base.

Usage: tools/check-patch-overlap.py --base FILE [--threshold 30] <patch> [...]

For every patch given, counts the added, deleted and context lines, and asks how much of the patch's own text is
text that already exists in the base file: a deleted line that is in the base is the base being carried back out,
and an added line that is already in the base is the base being carried in again. A patch that is a full-file
rewrite scores near 100% and a minimal hunk scores near 0%.

Why (2026-12-22): a public card patch carried 204 of its base's 219 lines back out (81% of its changed lines), so
the "source-free" packet published the owner's file anyway, line by line. in2 stopped the card. The rule this
enforces: changed lines that overlap the base must stay under the threshold (default 30%), and a patch that deletes
more than half the base is a rewrite whatever its percentage says.

--base is required: without the base file the ratio cannot be measured, and this tool says UNMEASURED rather than
passing. It exits 0 only when every patch is under the threshold, 1 when one is over, 2 when nothing was measured.
"""
import argparse
import pathlib
import sys


def unmeasured_no_base(patches):
    print('PATCH_OVERLAP_UNMEASURED %s no --base file named, so the overlap ratio cannot be measured'
          % (' '.join(patches) if patches else 'nothing measured'))
    return 2


def read_patch(path):
    plus = minus = ctx = 0
    added, deleted = [], []
    for line in pathlib.Path(path).read_text(encoding='utf-8', errors='replace').splitlines():
        if line.startswith('+++') or line.startswith('---') or line.startswith('@@'):
            continue
        if line.startswith('+'):
            plus += 1
            added.append(line[1:].rstrip())
        elif line.startswith('-'):
            minus += 1
            deleted.append(line[1:].rstrip())
        elif line.startswith(' '):
            ctx += 1
    return plus, minus, ctx, added, deleted


def main(argv):
    ap = argparse.ArgumentParser()
    # 2026-12-25 (main): `required=True` meant a run without --base never reached the UNMEASURED verdict this
    # tool documents - argparse printed usage and exited first, so the promise in the docstring was false. The
    # argument is optional to the parser and required by the measurement: without a base file the ratio cannot be
    # measured, and the tool says so with PATCH_OVERLAP_UNMEASURED and exit 2.
    ap.add_argument('--base', default=None, help='the base file the patch is against (required: without it nothing is measured)')
    ap.add_argument('--threshold', type=float, default=30.0)
    ap.add_argument('patches', nargs='+')
    a = ap.parse_args(argv)
    if a.base is None:
        return unmeasured_no_base(a.patches)
    base = pathlib.Path(a.base)
    if not base.is_file():
        # The base lives in a private tree and PATCH_BASE_DIR is a path to it: name the file, never the path.
        print('PATCH_OVERLAP_UNMEASURED %s no base file named %s' % (' '.join(a.patches), base.name))
        return 2
    base_lines = [l.rstrip() for l in base.read_text(encoding='utf-8', errors='replace').splitlines() if l.strip()]
    bset = set(base_lines)
    over = 0
    measured = 0
    for p in a.patches:
        plus, minus, ctx, added, deleted = read_patch(p)
        changed = plus + minus
        if not changed:
            print('PATCH_OVERLAP_EMPTY %s' % p)
            continue
        from_base = sum(1 for l in deleted if l in bset) + sum(1 for l in added if l in bset)
        pct = 100.0 * from_base / changed
        measured += 1
        rewrite = len(base_lines) > 0 and sum(1 for l in deleted if l in bset) > len(base_lines) / 2
        verdict = 'OVER' if (pct > a.threshold or rewrite) else 'OK'
        if verdict == 'OVER':
            over += 1
        print('PATCH_OVERLAP %s %s plus=%d minus=%d context=%d base_lines=%d from_base=%d pct=%.0f%% rewrite=%s threshold=%.0f%%'
              % (verdict, p, plus, minus, ctx, len(base_lines), from_base, pct, 'yes' if rewrite else 'no', a.threshold))
    if not measured:
        print('PATCH_OVERLAP_UNMEASURED nothing measured')
        return 2
    print('PATCH_OVERLAP_SUMMARY measured=%d over=%d' % (measured, over))
    return 1 if over else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
