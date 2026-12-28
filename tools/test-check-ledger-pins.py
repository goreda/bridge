#!/usr/bin/env python3
"""The ledger-pin gate's own proof.

Eighteen arms, twelve of them the offline ledger rules and three the online fetch path. The third is the legitimate work the refusal must not take away (rule 52): a row that records a pin the
reader cannot open, and says so with its date and its reason, passes. Without that arm the rule would demand that a
ledger about unpushed history either lie or be deleted.
"""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
CHECK = os.path.join(HERE, 'check-ledger-pins.py')
fails = 0
HEADER = 'path\tsource repo@sha\tcard\n'


def fixture(rows, ceiling=None, header=HEADER, head_decl=()):
    """A repository with one commit, a remote-tracking ref that points at it, a ledger, and an optional ceiling."""
    d = tempfile.mkdtemp()
    subprocess.run(['git', 'init', '-q', d], capture_output=True)
    subprocess.run(['git', '-C', d, '-c', 'user.email=f@l', '-c', 'user.name=f', 'commit', '-q', '--allow-empty', '-m', 'x'],
                   capture_output=True)
    head = subprocess.run(['git', '-C', d, 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip()
    subprocess.run(['git', '-C', d, 'update-ref', 'refs/remotes/origin/main', head], capture_output=True)
    os.makedirs(os.path.join(d, 'docs', 'bridge'), exist_ok=True)
    rows = [r.replace('{HEAD}', head) for r in rows]
    head_lines = ''.join(line + '\n' for line in head_decl)
    open(os.path.join(d, 'docs', 'CROUPIER.tsv'), 'w').write(head_lines + header + '\n'.join(rows) + '\n')
    if ceiling is not None:
        body = ['# fixture ceiling', 'ledger\tbare_unresolved\tmeasured']
        body += ['%s\t%d\t2026-12-28' % row for row in ceiling]
        open(os.path.join(d, 'docs', 'bridge', 'LEDGER-PIN-CEILING.tsv'), 'w').write('\n'.join(body) + '\n')
    return d, head


def run(d, *extra):
    p = subprocess.run([sys.executable, CHECK, os.path.join(d, 'docs', 'CROUPIER.tsv'), '--offline'] + list(extra),
                       capture_output=True, text=True)
    return p.returncode, p.stdout


def arm(name, d, want_rc, want, *extra):
    global fails
    rc, out = run(d, *extra)
    ok = rc == want_rc and all(w in out for w in want)
    print(('OK ' if ok else 'FAIL ') + name + ('' if ok else ': rc=%d out=%s' % (rc, out.strip()[:400])))
    if not ok:
        fails += 1
    shutil.rmtree(d, ignore_errors=True)


LEDGER = 'docs/CROUPIER.tsv'

# 1. a pin the reader can open passes.
d, head = fixture(['packets/a.md\tgoreda/bridge@{HEAD}\ta'], ceiling=[(LEDGER, 0)])
arm('a pin that resolves in the reader view passes', d, 0, ['resolved=1', 'LEDGER_PINS_OK'])

# 2. a bare pin that resolves nowhere is refused.
d, head = fixture(['packets/a.md\tgoreda/bridge@deadbeef1\ta'], ceiling=[(LEDGER, 0)])
arm('a bare pin that resolves nowhere is refused', d, 1, ['LEDGER_PIN_UNRESOLVED', 'LEDGER_PINS_GREW'])

# 3. the legitimate work: a named non-resolving reference with its date and its reason passes.
d, head = fixture(['packets/a.md\tgoreda/bridge@deadbeef1\ta\tunresolved-pin(2026-12-28: the history was rewritten '
                   'and the pre-rewrite objects were never pushed)'], ceiling=[(LEDGER, 0)])
arm('a dated, reasoned non-resolving reference passes', d, 0, ['marked=1', 'bare_unresolved=0', 'LEDGER_PINS_OK'])

# 4. a marker with no date does not count as a named reference.
d, head = fixture(['packets/a.md\tgoreda/bridge@deadbeef1\ta\tunresolved-pin(history rewritten)'], ceiling=[(LEDGER, 0)])
arm('a marker without a date is not a named reference', d, 1, ['bare_unresolved=1'])

# 5. a ledger with no pin column is not a green.
d, head = fixture(['packets/a.md\tgoreda/bridge\ta'], ceiling=[(LEDGER, 0)], header='path\tsource\tcard\n')
arm('a ledger with no pin column is refused', d, 2, ['LEDGER_PINS_NO_COLUMN'])

# 6. the ceiling: standing debt does not block, and it may not grow.
DATED_H = 'path\tsource repo@sha\tcard\tplaced_at\n'
BULK_H = ['# bulk-marker-from 2026-12-28']
d, head = fixture(['packets/a.md\tgoreda/bridge@deadbeef1\ta\t2026-11-21T18:55:02+03:00'],
                  ceiling=[(LEDGER, 2)], header=DATED_H, head_decl=BULK_H)
arm('standing debt below its ceiling passes and names its slack', d, 0,
    ['LEDGER_PINS_CEILING_SLACK', 'declared_bulk=1', 'LEDGER_PINS_DECLARED'])
d, head = fixture(['packets/a.md\tgoreda/bridge@deadbeef1\ta\t2026-11-21T18:55:02+03:00'],
                  ceiling=[(LEDGER, 1)], header=DATED_H, head_decl=BULK_H)
arm('standing debt exactly at its ceiling is declared, not green', d, 0, ['declared_bulk=1', 'LEDGER_PINS_DECLARED'])
d, head = fixture(['packets/a.md\tgoreda/bridge@deadbeef1\ta\t2026-11-21T18:55:02+03:00',
                   'packets/b.md\tgoreda/bridge@deadbeef2\tb\t2026-11-20T10:00:00+03:00'],
                  ceiling=[(LEDGER, 1)], header=DATED_H, head_decl=BULK_H)
arm('a ledger above its ceiling is refused', d, 1, ['declared_bulk=2', 'LEDGER_PINS_GREW', 'LEDGER_PINS_RED'])

# 7. a ledger with no ceiling row cannot pass unreviewed.
d, head = fixture(['packets/a.md\tgoreda/bridge@{HEAD}\ta'], ceiling=[])
arm('a ledger absent from the ceiling is refused', d, 1, ['LEDGER_PINS_NO_CEILING'])

# 8. the bulk marker and its date threshold: a row dated before the declaration is covered by the head, a row dated on
# or after it must carry its own marker, and a back-dated row cannot grow the covered count past its ceiling.
DATED = 'path\tsource repo@sha\tcard\tplaced_at\n'
BULK = ['# bulk-marker-from 2026-12-28']
d, head = fixture(['packets/old.md\tgoreda/bridge@deadbeef1\ta\t2026-11-21T18:55:02+03:00'],
                  ceiling=[(LEDGER, 1)], header=DATED, head_decl=BULK)
arm('a row dated before the bulk marker is DECLARED, and the verdict says so', d, 0,
    ['declared_bulk=1', 'bare_unresolved=0', 'LEDGER_PINS_DECLARED'])

d, head = fixture(['packets/new.md\tgoreda/bridge@deadbeef1\ta\t2026-12-28T09:00:00+03:00'],
                  ceiling=[(LEDGER, 0)], header=DATED, head_decl=BULK)
arm('a row dated on the marker day must carry its own marker', d, 1,
    ['bare_unresolved=1', 'LEDGER_PIN_UNRESOLVED', 'LEDGER_PINS_RED'])

d, head = fixture(['packets/old.md\tgoreda/bridge@deadbeef1\ta\t2026-11-21T18:55:02+03:00',
                   'packets/older.md\tgoreda/bridge@deadbeef2\tb\t2026-11-20T10:00:00+03:00'],
                  ceiling=[(LEDGER, 1)], header=DATED, head_decl=BULK)
arm('a back-dated row cannot grow the covered count past its ceiling', d, 1,
    ['declared_bulk=2', 'LEDGER_PINS_COVERED_GREW', 'LEDGER_PINS_RED'])

# 9. the online path: the gate fetches the tips it names, and its two new failure modes are separate sentences.
# 2026-12-28: before this, the gate took tips from `git ls-remote` and objects from whichever clone ran it, so in a
# repository taking a push a minute its normal output was NOT_RUN - and the NOT_RUN blamed the tips ("bad object <sha>")
# for a gap in its own inputs. These three arms are the fix's own proof.
EXTRA = []


def online_fixture(rows, ceiling=None, header=HEADER, head_decl=(), mode='ok'):
    """The same fixture, with a real remote (a bare clone of it) so the gate's fetch has something to fetch."""
    d, head = fixture(rows, ceiling=ceiling, header=header, head_decl=head_decl)
    if mode == 'no-remote':
        subprocess.run(['git', '-C', d, 'remote', 'add', 'origin', os.path.join(d, 'no-such-remote')],
                       capture_output=True)
        return d, head
    bare = d + '-bare'
    subprocess.run(['git', 'clone', '-q', '--bare', d, bare], capture_output=True)
    # The bare's branch must have the name the fixture's tracking ref already carries, so the fetch has nothing to
    # update - otherwise the fetch re-sends the very object this arm deleted and the arm proves nothing.
    subprocess.run(['git', '-C', bare, 'branch', '-m', 'main'], capture_output=True)
    EXTRA.append(bare)
    subprocess.run(['git', '-C', d, 'remote', 'add', 'origin', bare], capture_output=True)
    return d, head


def arm_online(name, d, want_rc, want):
    global fails
    p = subprocess.run([sys.executable, CHECK, os.path.join(d, 'docs', 'CROUPIER.tsv'), '--remote', 'origin'],
                       capture_output=True, text=True)
    ok = p.returncode == want_rc and all(w in p.stdout for w in want)
    print(('OK ' if ok else 'FAIL ') + name + ('' if ok else ': rc=%d out=%s' % (p.returncode, p.stdout.strip()[:400])))
    if not ok:
        fails += 1
    shutil.rmtree(d, ignore_errors=True)
    while EXTRA:
        shutil.rmtree(EXTRA.pop(), ignore_errors=True)


d, head = online_fixture(['packets/a.md	goreda/bridge@{HEAD}	a'], ceiling=[(LEDGER, 0)])
arm_online('the online path fetches its tips and judges them', d, 0,
           ['oracle=remote:origin', 'resolved=1', 'objects_from=clone:', 'LEDGER_PINS_OK'])

d, head = online_fixture(['packets/a.md	goreda/bridge@{HEAD}	a'], ceiling=[(LEDGER, 0)], mode='no-remote')
arm_online('a failed fetch is reported as a failed fetch, not as bad tips', d, 2,
           ['LEDGER_PINS_NOT_RUN', 'could not fetch origin'])

# 9c. The tip-absence branch itself. No healthy remote can produce "the tip was fetched and cannot be opened": a fetch
# heals a ref whose object is missing (measured 2026-12-28 - delete the tip's loose object, fetch, and it comes back),
# so this arm drives the branch directly instead of pretending to build that state. What it proves is the sentence and
# the exit code: an incomplete object database is a FINDING, not a NOT_RUN.
import importlib.util
import io

spec = importlib.util.spec_from_file_location('ledgerpins', CHECK)
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)
d, head = fixture(['packets/a.md	goreda/bridge@{HEAD}	a'], ceiling=[(LEDGER, 0)])
mod.REPO = d
mod.object_present = lambda sha: False
mod.reader_tips = lambda remote, offline: ([head], 'remote:origin')
buf = io.StringIO()
saved_argv, saved_out = sys.argv, sys.stdout
sys.argv, sys.stdout = [CHECK, os.path.join(d, 'docs', 'CROUPIER.tsv')], buf
try:
    rc = mod.main()
finally:
    sys.argv, sys.stdout = saved_argv, saved_out
out = buf.getvalue()
# A PIN THAT NAMES ANOTHER REPOSITORY IS RESOLVED AGAINST THAT REPOSITORY (main, 2026-12-28 16:48): a bridge oracle
# cannot resolve a `goreda/instinct@` pin by construction. When the named repository is not cloned here the pin is
# UNMEASURABLE - counted and named, not red - because a pin is not broken by the machine it is read on. The negative
# side of the same arm is the uncloned repo NOT being silently counted as resolved.
_d = tempfile.mkdtemp()
os.makedirs(os.path.join(_d, 'docs'), exist_ok=True)
_led = os.path.join(_d, 'docs', 'CROUPIER.tsv')
_hdr = 'card\tsource repo@sha\tdispatched_at\tstatus\n'
_row = 'a-card\tgoreda/not-on-this-box@' + 'a' * 40 + '\t2026-12-28T10:00:00+0300\tunlanded\n'
open(_led, 'w').write('# bulk-marker-from 2026-12-01\n' + _hdr + _row)
os.makedirs(os.path.join(_d, 'docs', 'bridge'), exist_ok=True)
_rel = os.path.relpath(os.path.join(_d, 'docs', 'CROUPIER.tsv'), os.path.dirname(HERE))
open(os.path.join(_d, 'docs', 'bridge', 'LEDGER-PIN-CEILING.tsv'), 'w').write(
    'ledger\tbare_unresolved\tmeasured\n%s\t0\t2026-12-28\n' % _rel)
_p = subprocess.run([sys.executable, CHECK, os.path.join(_d, 'docs', 'CROUPIER.tsv'), '--offline',
                     '--ceiling', os.path.join(_d, 'docs', 'bridge', 'LEDGER-PIN-CEILING.tsv')],
                    capture_output=True, text=True)
_out = _p.stdout
_good = _p.returncode == 0 and 'unmeasurable=1' in _out and 'LEDGER_PINS_UNMEASURABLE' in _out and 'resolved=1' not in _out
print(('OK  ' if _good else 'FAIL') + ' a pin naming an uncloned repository is unmeasurable, not resolved and not red -> rc=%d' % _p.returncode)
_arm_ok = _good

ok = _arm_ok and rc == 1 and 'LEDGER_PINS_INCOMPLETE_OBJECTS' in out and 'LEDGER_PINS_RED' in out and 'LEDGER_PINS_NOT_RUN' not in out
print(('OK ' if ok else 'FAIL ') + 'a fetched tip this clone cannot open is a finding, not a NOT_RUN'
      + ('' if ok else ': rc=%d out=%s' % (rc, out.strip()[:400])))
if not ok:
    fails += 1
shutil.rmtree(d, ignore_errors=True)

print('checks=%d fails=%d' % (15, fails))
if fails:
    print('SELFTEST_FAIL')
    sys.exit(1)
print('SELFTEST_OK')
