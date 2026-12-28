#!/usr/bin/env python3
"""The restricted-return class: red on the row that leaked, green on the row that replaced it.

Rule 198 says what a public row may say about a return a lab restricted to its card. On 2026-12-23 a dispatch row
carried the return's contents and its filing state, the row was corrected, and a later commit rewrote the file from
a copy older than the correction and put it back. The gate that existed read home paths, session ids, media names and
message ids; it had no class for this and printed fail=0 over a tree that carried four of these values.

The test sources the values it uses from the tree that carried it (4b6e6b19f), at run time. It never embeds them:
a test that carries the values is a second copy of the leak, and the reason the checker keeps its list in a private
repository applies to its tests too.

Arms:
  1. the row that leaked, from f20137fe2            -> red, RESTRICTED_ROW
  2. the row that replaced it, from HEAD            -> green on the restricted class
  3. the locator form (a private ledger anchor)     -> red, RESTRICTED_LOCATOR
  4. the filing-state form                          -> red, RESTRICTED_FILING
  5. a restricted row that says only what rule 198 allows -> green
  6. the private value list, when a value is present -> red, and the value is not printed
  7. the list absent                                -> the UNAVAILABLE line, structural half still runs
  8. the pre-push script on a ledger change with no list -> refused, and the message names the path it wanted
  9. a row that names a restriction class AND prints a count pair on the same line -> red, RESTRICTED_ROW
     (this arm is a real failure, not a constructed one: on 2026-12-28 the debt file's own correction row was
     refused for exactly this shape, at fail=1, and nothing was pushed while it was red)
 10. the same row with one number and no pair -> green, so the rule refuses the pair rather than the count
"""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
CHECKER = HERE / 'check-bridge-privacy.py'
PREPUSH = HERE / 'bridge-prepush.sh'
ROOT = HERE.parent


def git(root, *args):
    return subprocess.run(['git', '-C', str(root)] + list(args), capture_output=True, text=True)


def make_repo(tmp, name, files):
    root = Path(tmp) / name
    root.mkdir(parents=True)
    git(root, 'init', '-q')
    git(root, 'config', 'user.email', 'test@example.invalid')
    git(root, 'config', 'user.name', 'test')
    for rel, text in files.items():
        p = root / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text, encoding='utf-8')
    git(root, 'add', '-A')
    git(root, 'commit', '-q', '-m', 'fixture')
    return root


def run_checker(root, values=None):
    args = [sys.executable, str(CHECKER), '--root', str(root), '--no-commits']
    if values:
        args += ['--values', str(values)]
    env = dict(os.environ)
    env.pop('BRIDGE_PRIVACY_VALUES', None)
    return subprocess.run(args, capture_output=True, text=True, env=env)


def leaked_row():
    # 4b6e6b19f is the tree that carried the leak: the commit that rewrote the file from a pre-correction copy.
    p = git(ROOT, 'show', '4b6e6b19f:docs/DISPATCH.tsv')
    if p.returncode != 0:
        return None
    for line in p.stdout.splitlines():
        if line.startswith('implement-expire-is-idempotent\t') and 'RETURNED' in line:
            return line
    return None


def corrected_row():
    p = git(ROOT, 'show', 'HEAD:docs/DISPATCH.tsv')
    if p.returncode != 0:
        return None
    for line in p.stdout.splitlines():
        if line.startswith('implement-expire-is-idempotent\t'):
            return line
    return None


def contents_phrase(row):
    m = re.search(r'RETURNED \d{4}-\d\d-\d\d \d\d:\d\d:\d\d \((.+?)\)', row)
    return m.group(1) if m else ''


def main():
    fail = 0
    row = leaked_row()
    good = corrected_row()
    if not row or not good:
        print('FAIL the fixtures could not be read from the tree (4b6e6b19f and HEAD)')
        return 1
    phrase = contents_phrase(row)
    if not phrase:
        print('FAIL the leaked row carries no contents phrase to test with')
        return 1

    with tempfile.TemporaryDirectory() as tmp:
        root = make_repo(tmp, 'leaked', {'docs/DISPATCH.tsv': row + '\n'})
        r = run_checker(root)
        if r.returncode == 0 or not re.search(r'RESTRICTED_(ROW|FILING|LOCATOR|VALUE)\b', r.stdout):
            print('FAIL the row that leaked passed: rc=%d %r' % (r.returncode, r.stdout.splitlines()[-1:]))
            fail = 1
        if phrase in r.stdout:
            print('FAIL the checker printed the value it found')
            fail = 1

        root = make_repo(tmp, 'corrected', {'docs/DISPATCH.tsv': good + '\n'})
        r = run_checker(root)
        if r.returncode != 0 or re.search(r'RESTRICTED_(ROW|FILING|LOCATOR|VALUE)\b', r.stdout):
            print('FAIL the corrected row is not green: rc=%d %r' % (r.returncode, r.stdout.splitlines()[-1:]))
            fail = 1

        loc = ('implement-x\t1ns\t2026-12-23T00:00:00+03:00\t' + '0' * 40 +
               '\treturn-evidence=ledger-restricted-returns-digests#0419\n')
        root = make_repo(tmp, 'locator', {'docs/DISPATCH.tsv': loc})
        r = run_checker(root)
        if r.returncode == 0 or 'RESTRICTED_LOCATOR' not in r.stdout:
            print('FAIL the locator form passed')
            fail = 1

        fil = ('implement-x\t1ns\t2026-12-23T00:00:00+03:00\t' + '0' * 40 +
               '\tRETURNED and NOT YET FILED in RETURNS-1NS.md\n')
        root = make_repo(tmp, 'filing', {'docs/DISPATCH.tsv': fil})
        r = run_checker(root)
        if r.returncode == 0 or 'RESTRICTED_FILING' not in r.stdout:
            print('FAIL the filing-state form passed')
            fail = 1

        clean = ('implement-x\t1ns\t2026-12-23T00:00:00+03:00\t' + '0' * 40 +
                 '\tRETURNED 2026-12-23 04:31:02 - three files, held privately with their digests recorded '
                 'privately; a private record of the return exists and the desk holds it in the desk private '
                 'ledger; the return is restricted to the implement-x card and no publication approval was given; '
                 'it has not landed and the landing decision is not made here.\n')
        root = make_repo(tmp, 'clean', {'docs/DISPATCH.tsv': clean})
        r = run_checker(root)
        if r.returncode != 0 or 'RESTRICTED_ROW' in r.stdout:
            print('FAIL the allowed restricted row is not green')
            fail = 1

        values = Path(tmp) / 'values.txt'
        values.write_text('# fixture list, one value per line\n' + phrase + '\n', encoding='utf-8')
        root = make_repo(tmp, 'valued', {'docs/DISPATCH.tsv': row + '\n'})
        r = run_checker(root, values=values)
        if r.returncode == 0 or 'RESTRICTED_VALUE' not in r.stdout:
            print('FAIL the value list did not refuse the row that carries a value')
            fail = 1
        if phrase in r.stdout:
            print('FAIL the checker printed a value from the private list')
            fail = 1

        root = make_repo(tmp, 'nolist', {'docs/DISPATCH.tsv': row + '\n'})
        r = run_checker(root)
        if 'RESTRICTED_VALUES_UNAVAILABLE' not in r.stdout:
            print('FAIL the run without a list did not say the list was unavailable')
            fail = 1

        root = make_repo(tmp, 'prepush', {'RETURNS-1NS.md': '| a-card | 1ns | 2026-12-23 |\n',
                                          'README.md': 'base\n'})
        (root / 'tools').mkdir()
        (root / 'tools' / 'check-bridge-privacy.py').write_bytes(CHECKER.read_bytes())
        (root / 'tools' / 'bridge-prepush.sh').write_bytes(PREPUSH.read_bytes())
        git(root, 'add', '-A')
        git(root, 'commit', '-q', '-m', 'tools')
        git(root, 'update-ref', 'refs/remotes/origin/main', 'HEAD')
        (root / 'RETURNS-1NS.md').write_text('| a-card | 1ns | 2026-12-23 | changed\n', encoding='utf-8')
        git(root, 'commit', '-q', '-am', 'returns row')
        env = dict(os.environ)
        env['BRIDGE_PRIVACY_VALUES'] = str(Path(tmp) / 'does-not-exist.txt')
        p = subprocess.run(['bash', str(root / 'tools' / 'bridge-prepush.sh')], capture_output=True, text=True, env=env)
        if p.returncode == 0 or 'PREPUSH_REFUSED' not in p.stdout or 'RESTRICTED-VALUES' not in p.stdout:
            print('FAIL the pre-push script did not refuse a ledger push without the list: rc=%d %r'
                  % (p.returncode, p.stdout[-400:]))
            fail = 1

        pair_row = '| 1ns-1 | restricted return | 75/33 |\n'
        root = make_repo(tmp, 'countpair', {'docs/DISPATCH.tsv': pair_row})
        r = run_checker(root)
        if r.returncode == 0 or 'RESTRICTED_ROW' not in r.stdout:
            print('FAIL a restriction mark with a count pair on one line was not refused: rc=%d %r'
                  % (r.returncode, r.stdout.splitlines()[-1:]))
            fail = 1

        single_row = '| 1ns-1 | restricted return | 75 names in the private record |\n'
        root = make_repo(tmp, 'countsingle', {'docs/DISPATCH.tsv': single_row})
        r = run_checker(root)
        if r.returncode != 0:
            print('FAIL one number and no pair was refused, so the rule refuses the count rather than the pair: %r'
                  % (r.stdout.splitlines()[-1:],))
            fail = 1

    if not fail:
        print('RESTRICTED_CLASS_OK 10 arms: leaked row red, corrected row green, locator red, filing red, '
              'allowed row green, value red without printing it, no list says so, ledger push refused, '
              'count pair refused, single count allowed')
    return fail


if __name__ == '__main__':
    sys.exit(main())
