#!/usr/bin/env python3
"""A public packet is fit to be public, or it says why it is not (main, 2026-12-25 09:45).

Clearance's three measures - the row carries its pin, the card has a shape, the manifest matches the bytes byte for
byte - measure the packet's INTEGRITY. None of them measures whether the packet's CONTENT may sit on a public bridge,
and on 2026-12-25 a card cleared with a green verdict while its packet carried a product source file, a slice of one
and three fixtures derived from it. The right measure was green and the wrong question was asked.

The measure, one verdict per dispatch row:

  PUBLIC_SURFACE_OK              the packet carries no product source.
  PUBLIC_SURFACE_PRIVATE_OK      it carries product source, the card declares a private payload, and the row says
                                 the send is private ("private send carried" or "private send pending").
  PUBLIC_SURFACE_CARRIES_SOURCE  it carries product source and one of those two declarations is missing. Red.

Product source is a file whose extension is in SOURCE_EXT - .js is in the list because the same night's scan found
thirty rows carrying sync.js, logo-library.js and app.js that the older no-source gate let through, whose language
list stops at .mjs. A packet's own desk tools (run.sh, check.py, check.mjs, mutate.py and the like) are not product
source: they are written by the desk for the card and are named in DESK_TOOLS.

A file whose pin resolves in no commit is printed as PIN_UNRESOLVED and counted as its own number, never as a pass.

Every measurement here is of a COMMIT - the row's pin, or HEAD when the row has none. It never measures the working tree:
on 2026-12-25 this gate was given a working-tree mode for convenience, and the same tree then measured 91/0/24/1 with the
changes uncommitted and 65/0/50/1 once they were committed. A count that depends on whether someone had committed yet is
not a count, and the mode was removed the hour it was found.
"""
import argparse
import collections
import os
import re
import subprocess
import sys

SOURCE_EXT = ('.swift', '.c', '.h', '.m', '.mm', '.js', '.mjs', '.jsx', '.ts', '.tsx', '.lua')
# .py and .sh are source only when they sit under slices/ or fixture/, because the desk's own checkers are .py and .sh
# at the packet root and counting them would flag every card the desk writes. A copy of a product script under
# slices/ is the product's, whatever its extension - the 2026-12-25 audit found measure_write_step.py left behind
# in a packet whose card had been closed as source-free, because .py was not in this list at all.
SLICED_EXT = ('.py', '.sh', '.rb', '.pl')
DESK_TOOLS = {'run.sh', 'check.sh', 'check.py', 'check.mjs', 'mutate.py', 'verify.py', 'precut.sh',
              'check.js', 'arms.py', 'witness.py', 'regen.py'}
PRIVATE_DECL = ('private payload', 'private assignment', 'private send', 'held privately',
                'coordinates travel', 'private unreproducible', 'travel in the private')
ROW_PRIVATE = ('private send carried', 'private send pending')
TERMINAL = ('returned', 'closed', 'landed', 'superseded', 'retired', 'not-a-card-directory', 'withdrawn',
            # `not-a-card` is the vocabulary's word for a directory that is not a card packet; the legacy
            # `not-a-card-directory` was the only spelling this list knew, so a row that had declared itself a
            # non-card was still measured as one. Measured fix, not a relaxation: the row already said it.
            'not-a-card')


def cells(line):
    return line.rstrip('\n').split('\t')


def get(r, i):
    return r[i] if i < len(r) else ''


def packet_path(r):
    for c in r:
        m = re.search(r'packets/[A-Za-z0-9._/-]+', c)
        if m:
            return m.group(0).rstrip('.,`')
    return None


def tree(rev, path):
    p = subprocess.run(['git', 'ls-tree', '-r', '--name-only', rev, '--', path],
                       capture_output=True, text=True)
    if p.returncode != 0:
        return None
    return [l for l in p.stdout.split('\n') if l]


def blob(rev, path):
    p = subprocess.run(['git', 'show', f'{rev}:{path}'], capture_output=True, text=True)
    return p.stdout if p.returncode == 0 else ''


def is_source(f):
    low = f.lower()
    if low.endswith(SLICED_EXT):
        return ('/slices/' in low or '/fixture/' in low) and os.path.basename(low) not in DESK_TOOLS
    if not low.endswith(SOURCE_EXT):
        return False
    base = os.path.basename(low)
    return base not in DESK_TOOLS and '/tools/' not in low


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--dispatch', default='docs/DISPATCH.tsv')
    ap.add_argument('--changed', metavar='REF', nargs='?', const='HEAD~1',
                    help='only rows whose packet path this change touches')
    ap.add_argument('--json', action='store_true')
    a = ap.parse_args()

    if not os.path.exists(a.dispatch):
        print('PUBLIC_SURFACE_NOT_RUN no dispatch table at ' + a.dispatch)
        return 2
    rows = [cells(l) for l in open(a.dispatch, encoding='utf-8')][1:]
    changed = None
    if a.changed:
        p = subprocess.run(['git', 'diff', '--name-only', a.changed, '--', 'packets'],
                           capture_output=True, text=True)
        changed = [l for l in p.stdout.split('\n') if l]

    counts = collections.Counter()
    findings = []
    measured = 0
    for r in rows:
        status = get(r, 5).strip()
        if status.lower().startswith(TERMINAL):
            continue
        path = packet_path(r)
        if not path:
            continue
        if changed is not None and not any(c.startswith(path.rstrip('/') + '/') for c in changed):
            continue
        rev = get(r, 3).strip()
        if not re.fullmatch(r'[0-9a-f]{7,40}', rev):
            rev = 'HEAD'
        files = tree(rev, path)
        if files is None:
            counts['PIN_UNRESOLVED'] += 1
            print(f'PUBLIC_SURFACE_PIN_UNRESOLVED {get(r, 0)} pin {rev} does not resolve for {path}')
            continue
        if not files:
            files = tree('HEAD', path) or []
        measured += 1
        src = [f for f in files if is_source(f)]
        if not src:
            counts['PUBLIC_SURFACE_OK'] += 1
            continue
        card = ' '.join(blob(rev, f) for f in files
                        if os.path.basename(f) in ('SPEC.md', 'TASK.md')).lower()
        declared = any(k in card for k in PRIVATE_DECL)
        row_says = any(k in status.lower() for k in ROW_PRIVATE)
        if declared and row_says:
            counts['PUBLIC_SURFACE_PRIVATE_OK'] += 1
        else:
            counts['PUBLIC_SURFACE_CARRIES_SOURCE'] += 1
            why = []
            if not declared:
                why.append('the card declares no private payload')
            if not row_says:
                why.append('the row does not say the send is private')
            findings.append((get(r, 0), rev[:9], path, len(src), '; '.join(why)))

    for card, pin, path, n, why in findings:
        print(f'PUBLIC_SURFACE_CARRIES_SOURCE {card} pin {pin} files={n} - {why} - {path}')
    print('PUBLIC_SURFACE_MEASURES clearance measures the packet\'s integrity; it does not measure whether the '
          'packet\'s content may be public, and this gate is that second measure.')
    print(f"PUBLIC_SURFACE rows={measured} ok={counts['PUBLIC_SURFACE_OK']} "
          f"private_ok={counts['PUBLIC_SURFACE_PRIVATE_OK']} carries_source={counts['PUBLIC_SURFACE_CARRIES_SOURCE']} "
          f"pin_unresolved={counts['PIN_UNRESOLVED']}")
    if a.json:
        print(f'{{"rows": {measured}, "ok": {counts["PUBLIC_SURFACE_OK"]}, '
              f'"private_ok": {counts["PUBLIC_SURFACE_PRIVATE_OK"]}, '
              f'"carries_source": {counts["PUBLIC_SURFACE_CARRIES_SOURCE"]}, '
              f'"pin_unresolved": {counts["PIN_UNRESOLVED"]}}}')
    return 1 if counts['PUBLIC_SURFACE_CARRIES_SOURCE'] else 0


if __name__ == '__main__':
    sys.exit(main())
