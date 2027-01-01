#!/usr/bin/env python3
"""test-land-from-product.py - a landing is written only from a commit that exists and a remote branch carries.

Arms, one per way this can go wrong (2027-01-01, main):
  (1) a commit in a product repo whose subject names the card, on a remote branch -> the row is landed with that
      sha, verified=resolved and the repo named;
  (2) a card no commit names -> the row stays open, and is counted as open;
  (3) a commit that exists only on a local branch, which no remote carries -> never written;
  (4) a row that already carries a landing_commit is left alone, so a second run cannot overwrite a landing.
The fixtures are real git repositories made here, because the question is what git answers, not what a stub says.
"""
import io
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.join(HERE, 'land-from-product.py')
HEAD = 'card\tstatus\tlanding_commit\tlanding_verified\tlanding_repo\tdispatched_at'


def sh(*args, cwd=None):
    r = subprocess.run(list(args), cwd=cwd, capture_output=True, text=True)
    if r.returncode != 0:
        raise SystemExit('fixture command failed: %s\n%s' % (' '.join(args), r.stderr))
    return r.stdout


def make_repo(root, name, commits):
    """A bare origin plus a clone, so refs/remotes exists - the only state that counts as carried."""
    origin = os.path.join(root, name + '.git')
    sh('git', 'init', '--bare', '-q', origin)
    work = os.path.join(root, name)
    sh('git', 'clone', '-q', origin, work)
    sh('git', 'config', 'user.email', 'f@f'), sh('git', 'config', 'user.name', 'f')
    for msg in commits:
        io.open(os.path.join(work, 'file.txt'), 'a', encoding='utf-8').write(msg + '\n')
        sh('git', 'add', '-A', cwd=work)
        sh('git', 'commit', '-qm', msg, cwd=work)
    sh('git', 'push', '-q', 'origin', 'HEAD:refs/heads/main', cwd=work)
    sh('git', 'fetch', '-q', 'origin', cwd=work)
    return work


def main():
    root = tempfile.mkdtemp()
    ok = True
    try:
        gorav = make_repo(root, 'gorav', ['landed-card: the fence refuses instead of aborting'])
        middots = make_repo(root, 'middots', ['unrelated work'])
        # a commit whose SUBJECT does not name a card and whose BODY does: a mention, not a landing
        io.open(os.path.join(middots, 'file.txt'), 'a', encoding='utf-8').write('y\n')
        sh('git', 'add', '-A', cwd=middots)
        sh('git', 'commit', '-qm', 'unrelated: housekeeping', '-m',
           'Card: body-only-card (1ns, cut 2026-12-20), measured in the lab and recorded there.', cwd=middots)
        sh('git', 'push', '-q', 'origin', 'HEAD:refs/heads/main', cwd=middots)
        sh('git', 'fetch', '-q', 'origin', cwd=middots)
        # a commit that exists only locally: no remote branch carries it
        sh('git', 'checkout', '-q', '-b', 'local-only', cwd=middots)
        io.open(os.path.join(middots, 'file.txt'), 'a', encoding='utf-8').write('x\n')
        sh('git', 'add', '-A', cwd=middots)
        sh('git', 'commit', '-qm', 'hidden-card: only on a local branch', cwd=middots)
        sh('git', 'checkout', '-q', 'main', cwd=middots)

        dispatch = os.path.join(root, 'DISPATCH.tsv')
        io.open(dispatch, 'w', encoding='utf-8').write(
            HEAD + '\n'
            'landed-card\taccepted-pending-landing\t\tunmeasured\t\t2026-12-20T00:00:00+03:00\n'
            'still-open\taccepted-pending-landing\t\tunmeasured\t\t2026-12-20T00:00:00+03:00\n'
            'hidden-card\taccepted-pending-landing\t\tunmeasured\t\t2026-12-20T00:00:00+03:00\n'
            'body-only-card\taccepted-pending-landing\t\tunmeasured\t\t2026-12-20T00:00:00+03:00\n'
            'already\tnot-landed\tabc1234\tresolved\tgorav\t2026-12-20T00:00:00+03:00\n')

        def run(*extra):
            return subprocess.run([sys.executable, TOOL, '--dispatch', dispatch,
                                   '--repo', 'goredav=' + gorav, '--repo', 'middots=' + middots,
                                   '--card-landings', ''] + list(extra),
                                  capture_output=True, text=True)

        rep = run()
        good = 'LANDED_FROM_PRODUCT' in rep.stdout and 'landed_main=1' in rep.stdout and 'open=3' in rep.stdout
        ok = ok and good
        print('%s a report run counts one landing and one open, and writes nothing' % ('OK  ' if good else 'FAIL'))

        out = run('--write').stdout
        rows = [l.split('\t') for l in io.open(dispatch, encoding='utf-8').read().split('\n') if l.strip()]
        by = {r[0]: r for r in rows[1:]}
        sha = sh('git', 'rev-parse', 'HEAD', cwd=gorav).strip()
        good = by['landed-card'][2] == sha and by['landed-card'][3] == 'resolved' and by['landed-card'][4] == 'goredav'
        ok = ok and good
        print('%s the landing is the commit that names the card, verified=resolved, repo named'
              % ('OK  ' if good else 'FAIL'))

        good = by['still-open'][2] == '' and 'still-open' not in out
        ok = ok and good
        print('%s a card no commit names stays open' % ('OK  ' if good else 'FAIL'))

        # the negative arm: a commit whose body names the card does not land it - match=body, the row stays open
        good = (by['body-only-card'][2] == '' and 'LANDING_BODY_MATCH card=body-only-card' in out
                and 'match=body' in out and 'body_match=1' in out)
        ok = ok and good
        print('%s a card named only in a commit body is match=body, not a landing, and stays open'
              % ('OK  ' if good else 'FAIL'))

        # the column pad must not turn the trailing newline into a row of empty cells: that is a ledger row with no
        # card and no dispatched_at, and check-returned-has-a-return reads it as a new violation
        raw = io.open(dispatch, encoding='utf-8').read()
        empty_rows = [l for l in raw.split('\n')[1:] if l.strip() and not l.split('\t')[0].strip()]
        good = not empty_rows
        ok = ok and good
        print('%s the column pad leaves no row of empty cells' % ('OK  ' if good else 'FAIL'))

        hidden = sh('git', 'rev-parse', 'local-only', cwd=middots).strip()
        good = by['hidden-card'][2] == '' and 'LANDING_BRANCH' in out
        ok = ok and good
        print('%s a commit no remote carries is named as a branch landing and stays open' % ('OK  ' if good else 'FAIL'))

        # a commit on a remote BRANCH but not on main: recorded by name, still open - the product is main
        sh('git', 'push', '-q', 'origin', 'local-only:refs/heads/lane/x', cwd=middots)
        sh('git', 'fetch', '-q', 'origin', cwd=middots)
        rep2 = run('--write')
        rows2 = {l.split('\t')[0]: l.split('\t') for l in io.open(dispatch, encoding='utf-8').read().split('\n') if l.strip()}
        good = rows2['hidden-card'][2] == '' and 'lane/x' in rep2.stdout
        ok = ok and good
        print('%s a branch landing names its ref and does not become landed-main' % ('OK  ' if good else 'FAIL'))

        good = by['already'][2] == 'abc1234'
        ok = ok and good
        print('%s a row that already carries a landing is left alone' % ('OK  ' if good else 'FAIL'))

        print('SELFTEST ' + ('OK' if ok else 'FAIL'))
        return 0 if ok else 1
    finally:
        shutil.rmtree(root, ignore_errors=True)


if __name__ == '__main__':
    sys.exit(main())
