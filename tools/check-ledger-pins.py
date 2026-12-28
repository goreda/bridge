#!/usr/bin/env python3
"""A ledger pin must be a place a reader can open.

docs/CROUPIER.tsv names, for every file it records, the commit in the source repository the bytes came from:
`goreda/bridge@<sha>`. On 2026-12-28 a measurement in a fresh clone of origin showed 6463 of its 14852 rows naming a
commit that resolves in no ref of that clone: the history was rewritten and the pre-rewrite objects were never pushed.
The ledger still said, on every one of those rows, that the file came from a commit - and a reader following any of them
lands nowhere.

So the rule main set at 10:39 is a check and not a sentence: a pin must resolve in a fresh clone of origin. A row whose
pin does not resolve is written as a NAMED NON-RESOLVING REFERENCE with its date and its reason -

    unresolved-pin(2026-12-28: the history was rewritten and the pre-rewrite objects were never pushed)

- and this gate refuses a bare pin that resolves nowhere. The marker is the legitimate work the refusal must not take
away (rule 52): without it the rule would demand that a row about unpushed history either lie or be deleted, and a
ledger that cannot record what happened is worse than one with a dead pin.

THE ORACLE IS THE READER'S, not this clone's. The object set is built from the tips of the branches that exist on the
remote - `git ls-remote --heads` - and from those tips' history, so the answer does not depend on which clone runs the
gate. This is the same lesson as the locator gate's oracle an hour earlier, where a clone-local object database made one
commit measure 8556 findings in one place and 15307 in another.

Usage:
  tools/check-ledger-pins.py [<ledger.tsv>] [--remote origin] [--offline]

  <ledger.tsv>   defaults to docs/CROUPIER.tsv
  --remote       the remote whose branches define the reader's view; defaults to origin
  --offline      do not ask the remote; use this clone's remote-tracking refs and SAY SO on the coverage line
"""
import argparse
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PIN = re.compile(r'@([0-9a-f]{7,40})\b')
MARKER = re.compile(r'unresolved-pin\(\s*(\d{4}-\d{2}-\d{2})\s*:\s*([^)]+)\)')
SOURCE_COLUMN = 'source repo@sha'


REPO = ROOT


def git(*args, **kw):
    return subprocess.run(['git'] + list(args), cwd=kw.pop('cwd', REPO), capture_output=True, text=True, **kw)


def fetch_tips(remote):
    """The gate fetches the tips it names.

    2026-12-28: this gate took its tips from `git ls-remote` and its objects from whichever clone ran it, so in a
    repository taking a push a minute its normal output was NOT_RUN - and the NOT_RUN blamed the tips ("the tips could
    not be walked: bad object <sha>") for a gap in its own inputs, while that sha was the remote's main at that second.
    A sentence about a state the gate did not have is the same defect as a pin that resolves nowhere: it named
    something it had not fetched. So the gate fetches, and a failed fetch is reported as a failed fetch.
    """
    r = git('fetch', '--quiet', remote, '+refs/heads/*:refs/remotes/%s/*' % remote)
    if r.returncode != 0:
        # git's failure is a paragraph whose last line is "and the repository exists."; the line that says what broke
        # is the fatal: one, and a NOT_RUN that names the wrong sentence is the defect this change is about.
        lines = [ln for ln in (r.stderr or '').strip().split('\n') if ln.strip()]
        why = next((ln for ln in lines if ln.startswith(('fatal:', 'error:'))),
                   lines[-1] if lines else 'git fetch failed')
        return False, why
    return True, ''


def object_present(sha):
    return git('cat-file', '-e', sha).returncode == 0


def reader_tips(remote, offline):
    """The tips of the branches that exist on the remote - the branches a reader gets when they clone."""
    if not offline:
        ok, why = fetch_tips(remote)
        if not ok:
            print('LEDGER_PINS_NOT_RUN could not fetch %s: %s - the reader view is built from the remote branches, so '
                  'the tips this gate would judge are the ones it could not fetch. Fix the fetch, not the ledger.'
                  % (remote, why))
            return None, 'remote:%s' % remote
        r = git('ls-remote', '--heads', remote)
        if r.returncode == 0 and r.stdout.strip():
            return [line.split('\t')[0] for line in r.stdout.strip().split('\n')], 'remote:%s' % remote
        print('LEDGER_PINS_REMOTE_UNREADABLE remote=%s why=%s' % (remote, (r.stderr or 'no output').strip().split('\n')[-1]))
    r = git('for-each-ref', '--format=%(objectname)', 'refs/remotes/%s' % remote)
    tips = [x for x in r.stdout.split('\n') if x]
    return tips, 'remote-tracking:%s' % remote


def reachable(tips):
    """Every object a reader can open: the tips and their history."""
    if not tips:
        return []
    r = git('rev-list', '--objects', *tips)
    if r.returncode != 0:
        print('LEDGER_PINS_INCOMPLETE_OBJECTS the tips resolve and their history does not: %s - the object database '
              'this gate walked cannot open what the remote names, which is the shape of a shallow or partially '
              'fetched clone. That is a finding about the clone and not a NOT_RUN: the pins were not judged.'
              % (r.stderr.strip().split('\n')[-1] if r.stderr.strip() else 'git rev-list failed'))
        return None
    return sorted({line.split(' ')[0] for line in r.stdout.split('\n') if line})


def resolves(ids, tok):
    import bisect
    i = bisect.bisect_left(ids, tok)
    return i < len(ids) and ids[i].startswith(tok)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('ledger', nargs='?', default=os.path.join('docs', 'CROUPIER.tsv'))
    ap.add_argument('--remote', default='origin')
    ap.add_argument('--offline', action='store_true')
    ap.add_argument('--write-ceiling', action='store_true',
                    help='write docs/bridge/LEDGER-PIN-CEILING.tsv from what this run measures')
    ap.add_argument('--ceiling', default=None,
                    help='the ceiling file to judge against; defaults to docs/bridge/LEDGER-PIN-CEILING.tsv in the '
                         "ledger's own repository, so a fixture is judged by its own ceiling and not this repo's")
    args = ap.parse_args()
    path = args.ledger if os.path.isabs(args.ledger) else os.path.join(ROOT, args.ledger)
    if not os.path.exists(path):
        print('LEDGER_PINS_NO_INPUT %s does not exist, so nothing was read' % args.ledger)
        return 2
    # The ledger's own repository is the one the pins are about, so a fixture is measured against itself.
    global REPO
    top = subprocess.run(['git', '-C', os.path.dirname(path) or '.', 'rev-parse', '--show-toplevel'],
                         capture_output=True, text=True)
    REPO = top.stdout.strip() if top.returncode == 0 and top.stdout.strip() else ROOT
    lines = open(path, encoding='utf-8', errors='replace').read().split('\n')
    header = None
    start = 0
    for i, line in enumerate(lines):
        if line.startswith('#'):
            continue
        header = line.split('\t')
        start = i + 1
        break
    if not header or SOURCE_COLUMN not in header:
        print('LEDGER_PINS_NO_COLUMN %s has no %r column, so there is no pin to judge' % (args.ledger, SOURCE_COLUMN))
        return 2
    col = header.index(SOURCE_COLUMN)
    date_col = header.index('placed_at') if 'placed_at' in header else None
    # The bulk marker: rows dated before this day are covered by the declaration at the head of the ledger, because
    # 6463 identical row markers would be a column readers learn to skip (main, 2026-12-28 11:04). A row dated on or
    # after it must carry its own dated marker, so the class cannot grow by adding an undated row.
    bulk_from = None
    for line in lines:
        if not line.startswith('#'):
            continue
        m = re.search(r'bulk-marker-from\s+(\d{4}-\d{2}-\d{2})', line)
        if m:
            bulk_from = m.group(1)
    tips, where = reader_tips(args.remote, args.offline)
    if tips is None:
        # The fetch itself failed and the NOT_RUN above named it. There is no tip to judge, so there is no verdict.
        return 2
    if not tips:
        print('LEDGER_PINS_NO_ORACLE no tips under %s, so the reader view cannot be built and every pin would read as '
              'unresolved. Fetch the remote, or run with --offline in a clone that has remote-tracking refs.' % where)
        return 2
    absent = [t for t in tips if not object_present(t)]
    if absent:
        # A tip the gate fetched and still cannot open is an incomplete object database - the shape of a shallow or
        # partially fetched clone, which the 619 unresolved-pin card already records. It is a finding, not a NOT_RUN:
        # letting real incompleteness wear the NOT_RUN costume is how a gate becomes a colour readers skim past.
        print('LEDGER_PINS_INCOMPLETE_OBJECTS tip=%s does not open in this clone after the gate fetched it: the object '
              'database is incomplete, so the reader view cannot be built and the pins were not judged. This is a '
              'finding about the clone, not a NOT_RUN.' % absent[0])
        print('LEDGER_PINS_RED')
        return 1
    ids = reachable(tips)
    if ids is None:
        print('LEDGER_PINS_RED')
        return 1
    rows = pins = resolved = marked = covered = 0
    findings = []
    for n, line in enumerate(lines[start:], start=start + 1):
        if not line.strip() or line.startswith('#'):
            continue
        rows += 1
        cells = line.split('\t')
        if col >= len(cells):
            continue
        m = PIN.search(cells[col])
        if not m:
            continue
        pins += 1
        tok = m.group(1)
        if resolves(ids, tok):
            resolved += 1
            continue
        if MARKER.search(line):
            marked += 1
            continue
        row_date = None
        if date_col is not None and date_col < len(cells):
            dm = re.match(r'(\d{4}-\d{2}-\d{2})', cells[date_col])
            row_date = dm.group(1) if dm else None
        if bulk_from and row_date and row_date < bulk_from:
            covered += 1
            continue
        findings.append((n, tok))
    if args.write_ceiling:
        path_c = args.ceiling or os.path.join(REPO, 'docs', 'bridge', 'LEDGER-PIN-CEILING.tsv')
        body = ['# The ledger pin ceiling: how many bare non-resolving pins each ledger was measured to carry on a date.',
                '#',
                '# Shrink-only, the same discipline as the locator ceiling: a ledger above its row is refused, a ledger',
                '# absent from this file is refused, and a ledger below its row prints LEDGER_PINS_CEILING_SLACK so the row',
                '# is lowered in the change that paid the debt. A row is a measurement, not an allowance.',
                '#',
                '# Regenerate with: python3 tools/check-ledger-pins.py --write-ceiling',
                'ledger\tbare_unresolved\tmeasured']
        body.append('%s\t%d\t2026-12-28' % (os.path.relpath(path, REPO), covered))
        open(path_c, 'w', encoding='utf-8').write('\n'.join(body) + '\n')
        print('LEDGER_PINS_CEILING_WRITTEN %s bare_unresolved=%d' % ('docs/bridge/LEDGER-PIN-CEILING.tsv', len(findings)))
        return 0
    ceiling = {}
    cpath = args.ceiling or os.path.join(REPO, 'docs', 'bridge', 'LEDGER-PIN-CEILING.tsv')
    if os.path.exists(cpath):
        for line in open(cpath, encoding='utf-8'):
            if not line.strip() or line.startswith('#') or line.startswith('ledger\t'):
                continue
            cells = line.rstrip('\n').split('\t')
            if len(cells) >= 2:
                try:
                    ceiling[cells[0]] = int(cells[1])
                except ValueError:
                    pass
    bare = len(findings)
    key = os.path.relpath(path, REPO)
    row = ceiling.get(key)
    # Which object database was walked, in the same breath as the oracle: the two are different claims, and on
    # 2026-12-28 they disagreed without saying so. --offline says its own oracle; this clause names the clone either way.
    gitdir = git('rev-parse', '--absolute-git-dir').stdout.strip() or 'unknown'
    print('LEDGER_PINS_READS ledger=%s oracle=%s tips=%d objects=%d ceiling=%s objects_from=clone:%s'
          % (key, where, len(tips), len(ids), row if row is not None else 'absent', gitdir))
    print('LEDGER_PINS rows=%d pins=%d resolved=%d marked=%d covered_by_head=%d bare_unresolved=%d bulk_marker_from=%s'
          % (rows, pins, resolved, marked, covered, bare, bulk_from or 'none'))
    if row is None:
        print('LEDGER_PINS_NO_CEILING %s has no row in docs/bridge/LEDGER-PIN-CEILING.tsv, so a new ledger cannot pass '
              'unreviewed' % args.ledger)
        print('LEDGER_PINS_RED')
        return 1
    if covered > row:
        print('LEDGER_PINS_COVERED_GREW covered_by_head=%d ceiling=%d - a row dated before the bulk marker is covered '
              'only up to the ceiling, so a back-dated row cannot slip under the head declaration' % (covered, row))
    if bare:
        for n, tok in findings[:40]:
            print('%s:%d LEDGER_PIN_UNRESOLVED carries %r - the pin resolves in no ref of %s, and the row does not say '
                  'so. Write it as unresolved-pin(<date>: <reason>), or fix the pin.' % (key, n, tok, where))
    if bare or covered > row:
        print('LEDGER_PINS_GREW bare_unresolved=%d covered_by_head=%d ceiling=%d - the ceiling may only go down'
              % (bare, covered, row))
        print('LEDGER_PINS_RED')
        return 1
    if covered < row:
        print('LEDGER_PINS_CEILING_SLACK covered_by_head=%d ceiling=%d - lower the row to what the ledger carries now'
              % (covered, row))
    print('LEDGER_PINS_%s' % ('OK' if not bare else 'RED'))
    return 0


if __name__ == '__main__':
    sys.exit(main())
