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
ok = rc == 0 and 'CARD_PRIVACY_NO_CUT_PENDING' in out and 'none on a cut path' in out
print('OK --changed with only tools/ and docs/ pending is no cut, and green' if ok
      else 'FAIL --changed went red on a tools-only round: rc=%d %s' % (rc, out.strip()))
if not ok:
    fails += 1

# A cut path pending with no card text is the state rule 129 is about, and stays red.
os.makedirs(os.path.join(_repo, 'deliveries', 'd1'), exist_ok=True)
open(os.path.join(_repo, 'deliveries', 'd1', 'MANIFEST.tsv'), 'w').write('file\tsha256\n')
rc, out = _changed()
ok = rc != 0 and 'CARD_PRIVACY_NO_INPUT' in out and 'pending cut change' in out
print('OK --changed refuses a cut path with no card under packets/' if ok
      else 'FAIL --changed passed a cut that forgot its card: rc=%d %s' % (rc, out.strip()))
if not ok:
    fails += 1

print('checks=13 fails=%d' % fails)
if fails:
    print('SELFTEST_FAIL'); sys.exit(1)
print('SELFTEST_OK')
