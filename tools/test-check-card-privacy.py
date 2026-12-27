#!/usr/bin/env python3
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
FIX = os.path.join(HERE, 'tests', 'card-privacy')
CHECK = os.path.join(HERE, 'check-card-privacy.py')

def run(name):
    p = subprocess.run([sys.executable, CHECK, os.path.join(FIX, name)], capture_output=True, text=True)
    return p.returncode, p.stdout

fails = 0
for name, kind in (('good.md', None), ('bad-path.md', 'HOME_PATH'), ('bad-session.md', 'SESSION_ID'), ('bad-media.md', 'MEDIA_TAG')):
    rc, out = run(name)
    if kind is None:
        ok = rc == 0 and 'findings=0' in out
        print('OK %s passes' % name if ok else 'FAIL %s should pass: rc=%d %s' % (name, rc, out.strip()))
    else:
        ok = rc != 0 and kind in out
        print('OK %s refused on %s' % (name, kind) if ok else 'FAIL %s should fail on %s: rc=%d %s' % (name, kind, rc, out.strip()))
    if not ok:
        fails += 1
# Rule 129: an empty input set is a measurement error, not a clean packet.
import tempfile
_empty = tempfile.mkdtemp()
rc, out = subprocess.run([sys.executable, CHECK, _empty], capture_output=True, text=True).returncode, subprocess.run(
    [sys.executable, CHECK, _empty], capture_output=True, text=True).stdout
ok = rc != 0 and 'CARD_PRIVACY_NO_INPUT' in out
print('OK empty directory is refused as no input' if ok else 'FAIL empty directory went green: rc=%d %s' % (rc, out.strip()))
if not ok:
    fails += 1

# A card cut from 2026-12-20 carries SPEC.md, not TASK.md: the gate has to see it, and refuse it the same way.
import tempfile as _tf
_spec = _tf.mkdtemp()
os.makedirs(os.path.join(_spec, 'packets', 'dia-20261220-1205', 'spec-card'))
_clean = os.path.join(_spec, 'packets', 'dia-20261220-1205', 'spec-card', 'SPEC.md')
open(_clean, 'w').write('# card\n\nThe routed table fills two of the five cells.\n')
rc, out = subprocess.run([sys.executable, CHECK, os.path.join(_spec, 'packets')], capture_output=True, text=True).returncode, subprocess.run(
    [sys.executable, CHECK, os.path.join(_spec, 'packets')], capture_output=True, text=True).stdout
ok = rc == 0 and 'files=1' in out and 'findings=0' in out
print('OK a SPEC.md card is read and passes' if ok else 'FAIL a SPEC.md card was not read: rc=%d %s' % (rc, out.strip()))
if not ok:
    fails += 1

open(_clean, 'w').write('# card\n\nplayer=' + '20261220-120000-ab' + ' is the run the lab used.\n')
rc, out = subprocess.run([sys.executable, CHECK, os.path.join(_spec, 'packets')], capture_output=True, text=True).returncode, subprocess.run(
    [sys.executable, CHECK, os.path.join(_spec, 'packets')], capture_output=True, text=True).stdout
ok = rc != 0 and 'files=1' in out and 'SESSION_ID' in out
print('OK a synthetic identity in a SPEC.md card is refused' if ok else 'FAIL SPEC.md card went green on a session id: rc=%d %s' % (rc, out.strip()))
if not ok:
    fails += 1

# --changed: a cut reads the card text it adds or changes, and a packet already on the bridge stays out of it.
import tempfile as _tf2
import subprocess as _sp2

_repo = _tf2.mkdtemp()


def _git(*a):
    return _sp2.run(['git', '-C', _repo] + list(a), capture_output=True, text=True, check=True)


_git('init', '-q')
_git('config', 'user.email', 't@l')
_git('config', 'user.name', 't')
os.makedirs(os.path.join(_repo, 'packets', 'old-card'))
open(os.path.join(_repo, 'packets', 'old-card', 'SPEC.md'), 'w').write(
    '# old card\n\n' + '/Users/' + 'realname' + '/Downloads/x\n')
_git('add', '-A')
_git('commit', '-qm', 'a legacy packet already on the bridge')
# The gate resolves its base with `git rev-parse --verify origin/main`, and this fixture had no origin at all, so every
# --changed case below ran against a base that did not resolve. Until 9773ac204 an unresolvable base printed green with a
# zero in it, which is why this test was green while measuring nothing; that commit made the gate honest and this fixture
# the thing that fails. The fixture now carries the ref the gate reads, and the check below fails loudly if it loses it.
_git('update-ref', 'refs/remotes/origin/main', _git('rev-parse', 'HEAD').stdout.strip())
os.makedirs(os.path.join(_repo, 'packets', 'new-card'))
_new_spec = os.path.join(_repo, 'packets', 'new-card', 'SPEC.md')
open(_new_spec, 'w').write('# new card\n\nthe routed table fills two of the five cells.\n')


def _changed():
    p = _sp2.run([sys.executable, CHECK, '--changed'], cwd=_repo, capture_output=True, text=True)
    return p.returncode, p.stdout

# A fixture whose base does not resolve turns every case below into the same BASE_UNRESOLVED, five times, and says
# nothing about the gate. That is what this test did from 13:06Z on 2026-12-25, so the fixture is checked first.
_base_probe = _sp2.run(['git', '-C', _repo, 'rev-parse', '--verify', '--quiet', 'origin/main^{commit}'],
                       capture_output=True, text=True)
_ok = _base_probe.returncode == 0 and bool(_base_probe.stdout.strip())
print('OK the fixture has an origin/main for --changed to read' if _ok
      else 'FAIL the fixture has no origin/main, so every --changed case below measures nothing: rc=%d %s'
           % (_base_probe.returncode, _base_probe.stderr.strip()))
if not _ok:
    fails += 1


rc, out = _changed()
ok = rc == 0 and 'files=1' in out and 'findings=0' in out
print('OK --changed reads the new packet and leaves the legacy one alone' if ok
      else 'FAIL --changed did not scope to the new packet: rc=%d %s' % (rc, out.strip()))
if not ok:
    fails += 1

open(_new_spec, 'a').write('player=' + '20261220-120000-ab' + ' is the run the lab used.\n')
rc, out = _changed()
ok = rc != 0 and 'files=1' in out and 'SESSION_ID' in out
print('OK --changed refuses a synthetic identity in the packet being cut' if ok
      else 'FAIL --changed went green on a session id: rc=%d %s' % (rc, out.strip()))
if not ok:
    fails += 1

_git('add', '-A')
_git('commit', '-qm', 'the cut lands')
# The cut has landed, so the base moves with it. A fixture that leaves origin/main at the first commit keeps the landed
# card inside every later range, and the two cases below then read a card that is no longer pending.
_git('update-ref', 'refs/remotes/origin/main', _git('rev-parse', 'HEAD').stdout.strip())
rc, out = _changed()
ok = rc == 0 and 'CARD_PRIVACY_NO_CUT_PENDING' in out
print('OK --changed with nothing pending is no cut, and green' if ok
      else 'FAIL --changed went red on a clean tree: rc=%d %s' % (rc, out.strip()))
if not ok:
    fails += 1

# A round that touches tools/ or docs/ is not cutting anything, so there is no card to look for and no red to print.
open(os.path.join(_repo, 'docs-note.md'), 'w').write('a pending change that is not a card\n')
os.makedirs(os.path.join(_repo, 'tools'), exist_ok=True)
open(os.path.join(_repo, 'tools', 'a-gate.py'), 'w').write('# a pending tools change\n')
rc, out = _changed()
ok = rc == 0 and 'ledger=counted' in out and 'files_scanned=2' in out
print('OK --changed scans a tools/ and docs/ round like any other text file' if ok
      else 'FAIL --changed did not scan the tools-only round: rc=%d %s' % (rc, out.strip()))
if not ok:
    fails += 1

# A cut path is scanned like every other changed text file now; the card-filename list is gone.
os.makedirs(os.path.join(_repo, 'deliveries', 'd1'), exist_ok=True)
open(os.path.join(_repo, 'deliveries', 'd1', 'MANIFEST.tsv'), 'w').write('file\tsha256\n')
rc, out = _changed()
ok = rc == 0 and 'ledger=counted' in out and 'files_scanned=' in out
print('OK --changed scans a cut path\'s text file without a card list' if ok
      else 'FAIL --changed did not scan a changed cut path: rc=%d %s' % (rc, out.strip()))
if not ok:
    fails += 1

# The defect the inversion exists for: a public file that is not card text, carrying a product coordinate.
open(os.path.join(_repo, 'rig-note.md'), 'w').write('the seam is at Playback/Gorav.swift:1280 in the product tree\n')
rc, out = _changed()
ok = rc != 0 and 'PRODUCT_COORDINATE' in out
print('OK --changed refuses a product coordinate in a file that is not card text' if ok
      else 'FAIL a product coordinate outside card text went green: rc=%d %s' % (rc, out.strip()))
if not ok:
    fails += 1
os.remove(os.path.join(_repo, 'rig-note.md'))

# The default scope is the tree: a tree carrying such a file is red without anyone naming that file.
_tree = _tf2.mkdtemp()
os.makedirs(os.path.join(_tree, 'rig'))
open(os.path.join(_tree, 'rig', 'README.md'), 'w').write('measured at Playback/Gorav.swift:1280 and build.sh:13\n')
_p = _sp2.run([sys.executable, CHECK, '--tree', _tree], capture_output=True, text=True)
ok = _p.returncode != 0 and 'PRODUCT_COORDINATE' in _p.stdout and 'files_scanned=1' in _p.stdout
print('OK the default scope is the tree, and a product coordinate is refused' if ok
      else 'FAIL the whole-tree default went green on a coordinate: rc=%d %s' % (_p.returncode, _p.stdout.strip()))
if not ok:
    fails += 1

# The one named exception: a line reference into the bridge's own public file.
_exc = _tf2.mkdtemp()
os.makedirs(os.path.join(_exc, 'docs'))
open(os.path.join(_exc, 'docs', 'DISPATCH.tsv'), 'w').write('row\tsee DISPATCH.tsv:1006\n')
_p = _sp2.run([sys.executable, CHECK, '--tree', _exc], capture_output=True, text=True)
ok = _p.returncode == 0 and 'new=0' in _p.stdout and 'stale_rows=0' in _p.stdout
print('OK the named exception for the bridge\'s own file holds' if ok
      else 'FAIL the named exception did not hold: rc=%d %s' % (_p.returncode, _p.stdout.strip()))
if not ok:
    fails += 1

# A ledger row without a reason is refused, and a row whose finding is gone is stale: the ledger only shrinks.
_led = _tf2.mkdtemp()
os.makedirs(os.path.join(_led, 'tools'))
open(os.path.join(_led, 'tools', 'card-privacy-baseline.tsv'), 'w').write('some/file.md\tMEDIA_TAG\t1\t\n')
_p = _sp2.run([sys.executable, CHECK, '--tree', _led], capture_output=True, text=True)
ok = _p.returncode != 0 and 'CARD_PRIVACY_BASELINE_INVALID' in _p.stdout
print('OK a ledger row with no reason is refused' if ok
      else 'FAIL a ledger row with no reason passed: rc=%d %s' % (_p.returncode, _p.stdout.strip()))
if not ok:
    fails += 1

_led2 = _tf2.mkdtemp()
os.makedirs(os.path.join(_led2, 'tools'))
open(os.path.join(_led2, 'tools', 'card-privacy-baseline.tsv'), 'w').write(
    'gone/file.md\tMEDIA_TAG\t1\ta reason, but the finding is gone\n')
_p = _sp2.run([sys.executable, CHECK, '--tree', _led2], capture_output=True, text=True)
ok = _p.returncode != 0 and 'stale_rows=1' in _p.stdout
print('OK a ledger row whose finding is gone is stale and red' if ok
      else 'FAIL a stale ledger row went green: rc=%d %s' % (_p.returncode, _p.stdout.strip()))
if not ok:
    fails += 1

# Debt is carried, not touched: a file whose finding the ledger names stays green when it is edited, and a finding
# the ledger does not name is red at once. Measured 2026-12-27: with the ledger ignored here, one comment line in a
# debt file turned 255 old findings into a red, which made 2,247 files untouchable.
os.makedirs(os.path.join(_repo, 'tools'), exist_ok=True)
_debt = os.path.join(_repo, 'debt-note.md')
open(_debt, 'w').write('measured at Playback/Gorav.swift:1280\n')
_git('add', '-A')
_git('commit', '-qm', 'a file that carries one coordinate')
open(os.path.join(_repo, 'tools', 'card-privacy-baseline.tsv'), 'w').write(
    'debt-note.md\tPRODUCT_COORDINATE\t1\tcarried by the fixture, for this test only\n')
open(_debt, 'a').write('\nan edit that adds no finding\n')
rc, out = _changed()
ok = rc == 0 and 'carried=' in out and 'new=0' in out and 'ledger=counted' in out
print('OK an edit to a debt file carries its debt and stays green' if ok
      else 'FAIL editing a debt file went red on debt it already had: rc=%d %s' % (rc, out.strip()))
if not ok:
    fails += 1

open(_debt, 'a').write('\nand now a second one, at Playback/Gorav.swift:1300\n')
rc, out = _changed()
ok = rc != 0 and 'new=' in out and 'PRODUCT_COORDINATE' in out
print('OK a new coordinate in a debt file is red' if ok
      else 'FAIL a new coordinate in a debt file went green: rc=%d %s' % (rc, out.strip()))
if not ok:
    fails += 1

# The exceptions are printed by name, not only counted, so the next reader does not have to open the source.
ok = 'CARD_PRIVACY_EXCEPTION docs/DISPATCH.tsv' in out
print('OK the exceptions are named in the output' if ok
      else 'FAIL the exceptions are only counted: %s' % out.strip())
if not ok:
    fails += 1

# The output locates a finding and never measures the value: no text, and no length either, because a length is a
# search space for anyone who wants the value back.
ok = '<redacted>' in out and 'chars' not in out
print('OK a finding is located and redacted, with no length printed' if ok
      else 'FAIL the finding line measures the value: %s' % out.strip())
if not ok:
    fails += 1

print('checks=22 fails=%d' % fails)
if fails:
    print('SELFTEST_FAIL'); sys.exit(1)
print('SELFTEST_OK')
