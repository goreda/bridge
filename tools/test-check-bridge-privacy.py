#!/usr/bin/env python3
"""Two-way test for the tree gate: a clean tree passes, every dirty surface is refused.

Surfaces: an authored record, product source, a commit message. Classes: a real home directory, a session id,
a release tag, a resolution word, a media file name. Both directions are checked: the dirty case must be
refused, and the clean or vocabulary case must pass.
"""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
FIX = os.path.join(HERE, 'tests', 'bridge-privacy')
CHECK = os.path.join(HERE, 'check-bridge-privacy.py')
# Built at run time so this file is not itself a home path the gate would find.
REAL_HOME = '/Users/' + 'realname' + '/Downloads/x'

fails = 0


def run(root):
    p = subprocess.run([sys.executable, CHECK, '--root', root], capture_output=True, text=True)
    return p.returncode, p.stdout


def run_changed(root):
    p = subprocess.run([sys.executable, CHECK, '--root', root, '--changed'], capture_output=True, text=True,
                       env=dict(os.environ, GATE_BASE_SHA='HEAD'))
    return p.returncode, p.stdout


def repo(path, message='clean commit'):
    subprocess.run(['git', 'init', '-q', path], check=True)
    subprocess.run(['git', '-C', path, 'add', '-A'], check=True)
    subprocess.run(['git', '-C', path, '-c', 'user.email=t@l', '-c', 'user.name=t', 'commit', '-q', '-m', message],
                   check=True)
    return path


def check(name, ok, out):
    global fails
    tail = out.strip().splitlines()[-1] if out.strip() else ''
    print(('OK %s' % name) if ok else ('FAIL %s: %s' % (name, tail)))
    if not ok:
        fails += 1


tmp = tempfile.mkdtemp()
try:
    d = os.path.join(tmp, 'clean')
    shutil.copytree(os.path.join(FIX, 'clean'), d)
    repo(d)
    rc, out = run(d)
    check('clean tree passes', rc == 0 and 'hits=0' in out, out)

    # SKIPPED IS ITS OWN STATE (main, 2026-12-28 16:23): an empty diff means this run did not look, and a run that did
    # not look may not exit 0 - that read as a pass. The line carries the code it returns, so the line and the process
    # cannot disagree. The negative arm beside it is the red path further down: a changed file that carries a violation
    # must still exit 1, so 77 is not a way to make the gate quiet.
    rc, out = run_changed(d)
    check('empty diff is skipped, not passed', rc == 77 and 'BRIDGE_PRIVACY_SKIPPED' in out and 'exit=77' in out, out)

    # The red path of the growth check: a document the desk writes that names a product file this repository does
    # not carry has no debt row, so the class grew and the run must be refused by naming the file. A format string
    # that has never been exercised here is how a gate came to print a traceback instead of the file name.
    d = os.path.join(tmp, 'grown')
    shutil.copytree(os.path.join(FIX, 'clean'), d)
    with open(os.path.join(d, 'docs', 'grown.md'), 'w') as fh:
        fh.write('The card names PresenterThing.swift and nothing else.\n')
    repo(d)
    rc, out = run(d)
    check('a grown product-file-name class is refused and names the file',
          rc != 0 and 'PRODUCT_FILE_NAME_GROWN' in out and 'docs/grown.md' in out and 'Traceback' not in out, out)

    d = os.path.join(tmp, 'warn')
    shutil.copytree(os.path.join(FIX, 'warn'), d)
    repo(d)
    rc, out = run(d)
    # THE LINE AGREES WITH THE PROCESS (main, 2026-12-28 16:35): this fixture warns and does not fail, so the verdict
    # line carries a non-zero hit count beside fail=0 and the process exits 0. Before the rename the line printed
    # findings= with no code on it, so a reader took a non-zero number for a failure. The arm asserts the three facts
    # together, on the line: hits>0, fail=0, exit=0.
    _line = [l for l in out.splitlines() if l.startswith('BRIDGE_PRIVACY ')]
    _line = _line[-1] if _line else ''
    _hits = int((_line.split('hits=') + ['0'])[1].split()[0]) if 'hits=' in _line else -1
    check('resolution, fixture name and bare stamp warn only, and the line says hits>0 fail=0 exit=0',
          rc == 0 and 'fail=0' in out and 'RESOLUTION=' in out and 'MEDIA_FILE=' in out
          and _hits > 0 and 'exit=0' in _line, out)

    d = os.path.join(tmp, 'dirty')
    shutil.copytree(os.path.join(FIX, 'dirty'), d)
    repo(d)
    rc, out = run(d)
    check('authored home, session and release tag refused',
          rc != 0 and 'FAIL HOME_PATH' in out and 'FAIL SESSION_ID' in out and 'FAIL RELEASE_TAG' in out, out)
    check('source home blocks, source release tag warns',
          rc != 0 and 'source.py:1: FAIL HOME_PATH' in out and 'source.py:2: WARN RELEASE_TAG' in out, out)

    check('a message id in an authored record is refused',
          'FAIL MESSAGE_ID' in out, out)

    check('a truncated message id and a reaction id are refused too',
          rc != 0 and 'docs/message-id-truncated.md' in out and 'FAIL MESSAGE_ID' in out, out)

    d = os.path.join(tmp, 'commit')
    shutil.copytree(os.path.join(FIX, 'clean'), d)
    repo(d, message='round: measured under ' + REAL_HOME)
    rc, out = run(d)
    check('commit message home refused', rc != 0 and 'commit_HOME_PATH=' in out, out)

    d = os.path.join(tmp, 'anon')
    shutil.copytree(os.path.join(FIX, 'clean'), d)
    open(os.path.join(d, 'docs', 'anon.md'), 'w').write(
        'player=20260101-000000-0000 at /Users/builder/x, /Users/runner/y, /Users/x/z\n')
    repo(d)
    rc, out = run(d)
    check('anonymised session and placeholder homes pass', rc == 0 and 'SESSION_ID=' not in out, out)

    vendor = '/Users/' + 'Shared/gor-artifacts'
    d = os.path.join(tmp, 'shared')
    shutil.copytree(os.path.join(FIX, 'clean'), d)
    open(os.path.join(d, 'docs', 'vendor.md'), 'w').write('# vendor\n\nGOR_VENDOR=' + vendor + '/ffmpeg\n')
    repo(d)
    rc, out = run(d)
    check('the exact vendor path under the shared system directory passes', rc == 0, out)

    d = os.path.join(tmp, 'shared-name')
    shutil.copytree(os.path.join(FIX, 'clean'), d)
    open(os.path.join(d, 'docs', 'other.md'), 'w').write('# other\n\nStore=' + '/Users/' + 'Shared/abdu/artifacts\n')
    repo(d)
    rc, out = run(d)
    check('any other name under that directory is refused',
          rc != 0 and 'FAIL HOME_PATH' in out, out)

    d = os.path.join(tmp, 'bare-shared')
    shutil.copytree(os.path.join(FIX, 'clean'), d)
    open(os.path.join(d, 'docs', 'bare.md'), 'w').write('# bare\n\nStore=' + '/Users/' + 'Shared/gor-artifacts-other\n')
    repo(d)
    rc, out = run(d)
    check('a longer name that only starts with the allowed path is refused',
          rc != 0 and 'FAIL HOME_PATH' in out, out)

    # Rule 129: a gate that measured nothing cannot pass.
    d = os.path.join(tmp, 'empty')
    os.makedirs(d, exist_ok=True)
    subprocess.run(['git', 'init', '-q', d], check=True)
    subprocess.run(['git', '-C', d, '-c', 'user.email=t@l', '-c', 'user.name=t', 'commit', '-q', '--allow-empty',
                    '-m', 'init'], check=True)
    rc, out = run(d)
    check('an empty tree is refused as no input, not passed',
          rc != 0 and 'BRIDGE_PRIVACY_NO_INPUT' in out, out)

    rc, out = run(os.path.join(tmp, 'not-a-repo'))
    check('a root git cannot list is refused with one line, not a traceback',
          rc != 0 and 'BRIDGE_PRIVACY_NO_INPUT' in out and 'Traceback' not in out, out)

    d = os.path.join(tmp, 'snapshot')
    shutil.copytree(os.path.join(FIX, 'clean'), d)
    os.makedirs(os.path.join(d, 'snapshots', 'abc123'), exist_ok=True)
    shutil.copy(os.path.join(FIX, 'fixtures', 'snapshot-note.md'),
                os.path.join(d, 'snapshots', 'abc123', 'note.md'))
    repo(d)
    rc, out = run(d)
    check('a message id inside a snapshot copy is residue, not a refusal',
          rc == 0 and 'RESIDUE_MESSAGE_ID=1' in out, out)

    # The exemption is by file name: the approved fixture passes, the same id in any other file does not.
    exempt_rel = os.path.join('tools', 'tests', 'bridge-privacy', 'fixtures', 'snapshot-note.md')
    d = os.path.join(tmp, 'exempt-ok')
    os.makedirs(os.path.join(d, os.path.dirname(exempt_rel)))
    shutil.copy(os.path.join(FIX, 'fixtures', 'snapshot-note.md'), os.path.join(d, exempt_rel))
    repo(d)
    rc, out = run(d)
    check('the one exempt fixture passes where it lives',
          rc == 0 and 'hits=0' in out and 'exempt: 1 file' in out, out)

    d = os.path.join(tmp, 'exempt-elsewhere')
    os.makedirs(os.path.join(d, os.path.dirname(exempt_rel)))
    shutil.copy(os.path.join(FIX, 'fixtures', 'snapshot-note.md'), os.path.join(d, exempt_rel))
    shutil.copy(os.path.join(FIX, 'fixtures', 'snapshot-note.md'),
                os.path.join(d, os.path.dirname(exempt_rel), 'other-note.md'))
    repo(d)
    rc, out = run(d)
    check('the same message id in another file under tools/tests/ is refused',
          rc != 0 and 'FAIL MESSAGE_ID' in out, out)

    d = os.path.join(tmp, 'home-name')
    shutil.copytree(os.path.join(FIX, 'clean'), d)
    open(os.path.join(d, 'docs', 'home2.md'), 'w').write('# home\n\nPath=' + '/Users/' + 'abdu/x\n')
    repo(d)
    rc, out = run(d)
    check('a real home name is refused', rc != 0 and 'FAIL HOME_PATH' in out, out)
finally:
    shutil.rmtree(tmp, ignore_errors=True)

    # The ingestion mode: a payload before it is mirrored, and the mirror commit's message.
    d = os.path.join(tmp, 'incoming-dirty')
    os.makedirs(os.path.join(d, 'files'))
    open(os.path.join(d, 'files', 'A.swift'), 'w').write('let p = "' + '/Users/' + 'realname' + '/x"\n')
    p = subprocess.run([sys.executable, CHECK, '--incoming', d, '--as', 'returns/1ns-1'],
                       capture_output=True, text=True)
    check('an incoming product file with a home path is refused',
          p.returncode != 0 and 'FAIL HOME_PATH' in p.stdout and 'returns/1ns-1/files/A.swift' in p.stdout, p.stdout)

    d = os.path.join(tmp, 'incoming-clean')
    os.makedirs(os.path.join(d, 'files'))
    open(os.path.join(d, 'files', 'A.swift'), 'w').write('let x = 1\n')
    p = subprocess.run([sys.executable, CHECK, '--incoming', d, '--as', 'returns/1ns-1'],
                       capture_output=True, text=True)
    check('an incoming product file with no finding passes',
          p.returncode == 0 and 'fail=0' in p.stdout, p.stdout)

    d = os.path.join(tmp, 'incoming-empty')
    os.makedirs(d)
    p = subprocess.run([sys.executable, CHECK, '--incoming', d], capture_output=True, text=True)
    check('an empty payload is refused as no input',
          p.returncode != 0 and 'BRIDGE_PRIVACY_NO_INPUT' in p.stdout, p.stdout)

    p = subprocess.run([sys.executable, CHECK, '--message', 'returns: 1ns-1 mirrored, sums 5/5'],
                       capture_output=True, text=True)
    check('a clean mirror commit message passes', p.returncode == 0 and 'fail=0' in p.stdout, p.stdout)

    p = subprocess.run([sys.executable, CHECK, '--message', 'the line read ' + REAL_HOME],
                       capture_output=True, text=True)
    check('a mirror commit message with a home path is refused',
          p.returncode != 0 and 'FAIL HOME_PATH' in p.stdout, p.stdout)

    p = subprocess.run([sys.executable, CHECK, '--message', ''],
                       capture_output=True, text=True)
    check('an empty mirror commit message is refused',
          p.returncode != 0 and 'EMPTY' in p.stdout, p.stdout)

print('checks=20 fails=%d' % fails)
if fails:
    print('SELFTEST_FAIL')
    sys.exit(1)
print('SELFTEST_OK')
