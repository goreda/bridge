#!/usr/bin/env python3
"""Read a dispatch edit before it is committed: which rows did it touch, and are those the rows it meant to touch.

Why (2026-12-26): a script edited docs/DISPATCH.tsv by row number and was off by one, so it marked two unrelated
cards superseded. It was caught before the push, but only because a human looked. A row edit is a pointer edit:
one row moved is one card's record changed. So the changed rows are printed with their card names, and the edit is
red when a changed row's card is not one of the cards the caller says it meant to change.

Usage:
    tools/dispatch-edit-check.py --expect-card <card> [--expect-card <card> ...] [--base origin/main]
Prints one EDIT_ROW line per changed row, then a summary with the row count before and after.
Exit: 0 = every changed row is an expected card, 1 = a changed row is not, 2 = the diff could not be read.
"""
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PATH = 'docs/DISPATCH.tsv'


def main(argv):
    base = 'origin/main'
    if '--base' in argv:
        base = argv[argv.index('--base') + 1]
    expect = [argv[i + 1] for i, a in enumerate(argv) if a == '--expect-card']
    if not expect:
        print('EDIT_NO_EXPECTATION: give at least one --expect-card; an edit with no expected card cannot be checked')
        return 2
    diff = subprocess.run(['git', 'diff', '-U0', base, '--', PATH], cwd=str(ROOT),
                          capture_output=True, text=True)
    if diff.returncode != 0:
        print('EDIT_DIFF_FAILED %s: %s' % (base, (diff.stderr or '').strip()[:200]))
        return 2
    before = subprocess.run(['git', 'show', '%s:%s' % (base, PATH)], cwd=str(ROOT),
                            capture_output=True, text=True).stdout.split('\n')
    after = (ROOT / PATH).read_text().split('\n')
    hdr = after[0].split('\t')
    icard = hdr.index('card')
    changed = []
    for ln in diff.stdout.split('\n'):
        m = ln.startswith('@@') and ln.split()
        if not m:
            continue
        plus = [t for t in ln.split() if t.startswith('+')][0]
        start = int(plus[1:].split(',')[0])
        changed.append(start)
    unexpected = []
    for start in changed:
        f = after[start - 1].split('\t') if start - 1 < len(after) else []
        card = f[icard] if len(f) > icard else ''
        fields = len(f)
        print('EDIT_ROW line=%d card=%s fields=%d' % (start, card or '(none)', fields))
        if card not in expect:
            unexpected.append((start, card))
        if fields != len(hdr):
            print('EDIT_ROW_WIDTH line=%d fields=%d header=%d' % (start, fields, len(hdr)))
    for n, card in unexpected:
        print('EDIT_UNEXPECTED line=%d card=%s: this row was not one of the cards the edit meant to change'
              % (n, card or '(none)'))
    print('EDIT_SUMMARY rows_before=%d rows_after=%d changed_rows=%d expected_cards=%d unexpected=%d'
          % (len([l for l in before[1:] if l.strip()]), len([l for l in after[1:] if l.strip()]),
             len(changed), len(set(expect)), len(unexpected)))
    return 1 if unexpected else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
