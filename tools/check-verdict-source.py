#!/usr/bin/env python3
"""A verdict provenance cell points at something (main, 2026-12-26 01:38).

The round-time check in tools/verify-croupier.py can only resolve a cell that points at something: a citation
`<file>:<line>` whose line names the card, or a named measurement (`measured <date> <time>`, `desk run <time>`,
`peer record <stamp>`). Prose about the disposition is true and is not a citation, so on 2026-12-26 a cell
rewritten at 00:50 - "record H-0993: in2 returned the card and the desk closed it without a rerun; ..." - was
not read by anything until the 01:35 round, which reported bad=1.

So the same shape test runs here, in prepush, on the rows docs/DISPATCH.tsv changes. The definition is not
copied: the regexes are loaded from verify-croupier.py itself and the resolver is tools/verdict_source.py, which
verify-croupier.py uses too, because two definitions of one rule is how the allow list came to disagree with itself
(DESK-RULES 37).

  --changed [--base SHA]   judge the rows this push changes; base defaults to GATE_BASE_SHA, then origin/main
  --paths FILE...          judge whole dispatch files, for a run by hand

Exit 0 when every changed verdict row points at something, 1 when one does not, and 1 with no count when the
base cannot be resolved - a gate that cannot resolve its base has measured nothing.
"""
import argparse
import importlib.util
import os
import pathlib
import re
import subprocess
import sys

import verdict_source as vresolve  # noqa: E402  (tools/ is the script directory)

HERE = pathlib.Path(__file__).resolve().parent
DISPATCH = 'docs/DISPATCH.tsv'


def load_round_check():
    """The round-time gate, imported for its regexes and nothing else."""
    spec = importlib.util.spec_from_file_location('verify_croupier', HERE / 'verify-croupier.py')
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def rows_from_diff(base):
    """(card, status, source) for every row docs/DISPATCH.tsv adds between base and HEAD."""
    p = subprocess.run(['git', 'diff', '-U0', base, '--', DISPATCH], capture_output=True, text=True)
    if p.returncode != 0:
        return None, p.stderr.strip()
    rows = []
    for line in p.stdout.split('\n'):
        if not line.startswith('+') or line.startswith('+++'):
            continue
        f = line[1:].split('\t')
        if len(f) < 7:
            continue
        rows.append((f[0].strip(), f[5].strip(), f[6].strip()))
    return rows, None


def rows_from_file(path):
    rows = []
    for line in pathlib.Path(path).read_text(encoding='utf-8').split('\n')[1:]:
        f = line.split('\t')
        if len(f) >= 7:
            rows.append((f[0].strip(), f[5].strip(), f[6].strip()))
    return rows


def judge(card, src, vc, root):
    """(ok, why). The classes are the round gate's own, in its own order, and the resolver is shared with it:
    tools/verdict_source.py. Two tools reading one field with two resolvers is how this field came to be red in one
    gate and green in another on 2026-12-26."""
    ok, why, _ = vresolve.resolve(src, card, root, [vc.PEER_SOURCE, vc.NAMED_MEASUREMENT, vc.PRIVATE_SRC])
    return ok, why


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument('--changed', action='store_true')
    ap.add_argument('--base', default=None)
    ap.add_argument('--paths', nargs='*', default=None)
    a = ap.parse_args(argv)
    root = HERE.parent
    vc = load_round_check()

    if a.paths:
        rows, err = [(c, s, x) for p in a.paths for (c, s, x) in rows_from_file(p)], None
    else:
        base = a.base or os.environ.get('GATE_BASE_SHA') or 'origin/main'
        rows, err = rows_from_diff(base)
        if err is not None:
            print('VERDICT_SOURCE_BASE_UNRESOLVED base=%s: %s' % (base, err))
            return 1
    checked = bad = 0
    for card, status, src in rows:
        if not status.startswith('returned'):
            continue
        checked += 1
        if not src or src == '-':
            print('VERDICT_NO_SOURCE %s: status says returned and the provenance cell is empty' % card)
            bad += 1
            continue
        ok, why = judge(card, src, vc, root)
        if not ok:
            print('VERDICT_SOURCE_SHAPE %s %r: %s' % (card, src[:120], why))
            bad += 1
    # 2026-12-29 (main): zero is its own outcome, and it says where this gate looks. It judged no row at 3b31606ae
    # because the push changed a `landed` row and this gate's scope is the rows whose status says `returned`; it
    # printed `OK` over that, and `checked=0 OK` reads as a pass over the column rather than a pass over an empty
    # slice of it. Same line shape as check-card-acceptance.py and check-cut-is-queued.py: NOTHING_TO_MEASURE, the
    # scope named, rc=0 - a gate that is always red is as invisible as one that never fires.
    if checked == 0:
        print('VERDICT_SOURCE_NOTHING_TO_MEASURE scope=status:returned rows=%d checked=0 '
              'not-this-row: no row in scope carries a status starting `returned`' % len(rows))
        return 0
    # THE VERDICT WORD IS A TOKEN, NOT A COLUMN (2026-12-31). This line read `VERDICT_SOURCE OK rows=...` and the
    # pre-push classifier reads the FIRST token of the last line: it saw `VERDICT_SOURCE`, class=none, and refused the
    # push for having no verdict - which was true of the line, not of the run. Found when a change of mine put 108 rows
    # in this gate's scope for the first time, so the run stopped printing the NOTHING_TO_MEASURE line that used to
    # carry its verdict.
    print('VERDICT_SOURCE_%s rows=%d checked=%d bad=%d'
          % ('OK' if not bad else 'RED', len(rows), checked, bad))
    return 0 if not bad else 1


if __name__ == '__main__':
    sys.exit(main())
