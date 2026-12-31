#!/usr/bin/env python3
"""The depth split's own proof: "I could not resolve it" is not "this repository does not carry it".

main, 2026-12-31 10:23: "`check-public-locators` 'cozulemedi'yi 'sizinti'den AYIRSIN ... ayri sayac + ayri verdict
sinifi. CI maliyeti sifir, workflow'lara dokunma."

Three arms, on a fixture repository built here, so the answer does not depend on this clone's depth:
  1. FULL clone: the hex token in docs/n.md names a commit this clone carries -> PUBLIC_LOCATORS_OK, rc=0.
  2. SHALLOW clone (depth 1) of the same repository, same commit: that commit is outside the graft, so the token
     cannot be resolved -> PUBLIC_LOCATORS_NOT_MEASURABLE, rc=2, depth_unresolved>=1, and NOT PUBLIC_LOCATORS_RED.
     This is the arm that was missing: before the split, arm 2 printed RED with new>0.
  3. FULL clone with a token that resolves nowhere even here, on a surface the ceiling does not carry -> RED, rc=1.
     The leak class still works; the split did not buy silence.
"""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
GATE = os.path.join(HERE, 'check-public-locators.py')
fails = 0


def sh(cmd, cwd):
    return subprocess.run(cmd, cwd=cwd, capture_output=True, text=True)


def commit(repo, msg):
    sh(['git', 'add', '-A'], repo)
    sh(['git', '-c', 'user.name=t', '-c', 'user.email=t@t', 'commit', '-q', '-m', msg], repo)


def arm(name, cond, detail=''):
    global fails
    print(('OK ' if cond else 'FAIL ') + name + ('' if cond else ': ' + detail[:260]))
    if not cond:
        fails += 1


def run(repo):
    os.makedirs(os.path.join(repo, 'tools'), exist_ok=True)
    shutil.copy(GATE, os.path.join(repo, 'tools', 'check-public-locators.py'))
    r = sh([sys.executable, 'tools/check-public-locators.py'], repo)
    last = [l for l in r.stdout.splitlines() if l.strip()]
    return r.returncode, r.stdout, (last[-1] if last else '')


base = tempfile.mkdtemp(prefix='loc-depth-')
try:
    full = os.path.join(base, 'full')
    os.makedirs(os.path.join(full, 'docs', 'bridge'))
    sh(['git', 'init', '-q'], full)
    open(os.path.join(full, 'docs', 'seed.md'), 'w').write('seed\n')
    commit(full, 'seed')
    seed = sh(['git', 'rev-parse', 'HEAD'], full).stdout.strip()
    # the token is a commit this repository carries, written after that commit exists
    open(os.path.join(full, 'docs', 'n.md'), 'w').write('base %s\n' % seed)
    open(os.path.join(full, 'docs', 'bridge', 'PUBLIC-LOCATOR-CEILING.tsv'), 'w').write(
        '# fixture ceiling\ndocs/n.md\t1\t1\nTOTAL\t1\t1\n')
    commit(full, 'the record names its base')

    rc, out, last = run(full)
    arm('FULL clone: a token this clone carries is OK (rc=0)', rc == 0 and 'PUBLIC_LOCATORS_OK' in last,
        'rc=%d last=%s' % (rc, last))

    shallow = os.path.join(base, 'shallow')
    sh(['git', 'clone', '-q', '--depth', '1', 'file://' + full, shallow], base)
    depth = sh(['git', 'rev-parse', '--is-shallow-repository'], shallow).stdout.strip()
    rc, out, last = run(shallow)
    arm('SHALLOW clone of the same commit: NOT_MEASURABLE (rc=2), the depth count named, and NOT RED',
        depth == 'true' and rc == 2 and 'PUBLIC_LOCATORS_NOT_MEASURABLE' in last
        and 'PUBLIC_LOCATORS_RED' not in out and 'depth_unresolved_tokens=' in last,
        'depth=%s rc=%d last=%s' % (depth, rc, last))

    # a token that resolves nowhere, on a surface the ceiling does not carry
    open(os.path.join(full, 'docs', 'm.md'), 'w').write('see abcdef1234 for the thing\n')
    commit(full, 'a token that resolves nowhere')
    rc, out, last = run(full)
    arm('FULL clone: a token that resolves nowhere is still RED (rc=1)', rc == 1 and 'PUBLIC_LOCATORS_RED' in last,
        'rc=%d last=%s' % (rc, last))
finally:
    shutil.rmtree(base, ignore_errors=True)

print('checks=3 fails=%d' % fails)
if fails:
    print('SELFTEST_FAIL')
    sys.exit(1)
print('SELFTEST_OK')
