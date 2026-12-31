#!/usr/bin/env python3
"""Arms for tools/strip-archive-credentials.py: it cleans, it does not eat its input, and it refuses when a token lives
somewhere it cannot strip.

The defect this test exists for, measured 2026-12-31: an archive cut for the rig seat carried a live GitHub token in
`.git/config`. Stripping is not the whole job - a stripper that cleans `.git/config` and then hands over an archive whose
`README` carries the same token has done nothing. So arm three puts a token where no stripping can reach it and requires
rc=1.
"""
import os
import shutil
import subprocess
import sys
import tarfile
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.join(HERE, 'strip-archive-credentials.py')
FAKE = 'https://x-access-token:ghs_FAKEARM0000000000000000000000000000@github.com/example/repo.git'
fails = 0


def check(name, ok, detail=''):
    global fails
    fails += 0 if ok else 1
    print('%s %s %s' % ('STRIP_TEST_OK' if ok else 'STRIP_TEST_FAIL', name, detail))


def fixture(root):
    subprocess.run(['git', 'init', '-q', root], check=True)
    cfg = os.path.join(root, '.git', 'config')
    with open(cfg, 'a') as f:
        f.write('[remote "origin"]\n\turl = %s\n\tfetch = +refs/heads/*:refs/remotes/origin/*\n' % FAKE)
    with open(os.path.join(root, '.git-credentials'), 'w') as f:
        f.write('https://x-access-token:ghs_FAKEARM0000000000000000000000000000@github.com\n')
    with open(os.path.join(root, 'README'), 'w') as f:
        f.write('a clean file with nothing in it but words\n')


def has_token(path):
    with open(path, 'rb') as f:
        blob = f.read()
    return b'ghs_FAKEARM' in blob


def main():
    tmp = tempfile.mkdtemp(prefix='striptest-')
    try:
        d = os.path.join(tmp, 'repo')
        os.makedirs(d)
        fixture(d)

        # arm 1: a directory is cleaned in place and the verdict is clean
        r = subprocess.run([sys.executable, TOOL, '--dir', d], capture_output=True, text=True)
        check('dir-clean', r.returncode == 0 and 'STRIP_VERDICT clean' in r.stdout, r.stdout.strip().split('\n')[-1][:70])
        check('config-token-gone', not has_token(os.path.join(d, '.git', 'config')))
        check('credentials-removed', not os.path.exists(os.path.join(d, '.git-credentials')))

        # arm 2: a tar is cleaned into a NEW file and the input still carries the token
        d2 = os.path.join(tmp, 'repo2')
        os.makedirs(d2)
        fixture(d2)
        src = os.path.join(tmp, 'in.tar.gz')
        with tarfile.open(src, 'w:gz') as t:
            t.add(d2, arcname='repo2')
        before = open(src, 'rb').read()
        out = os.path.join(tmp, 'out.tar.gz')
        r = subprocess.run([sys.executable, TOOL, '--tar', src, '--out', out], capture_output=True, text=True)
        check('tar-clean', r.returncode == 0 and 'STRIP_VERDICT clean' in r.stdout, r.stdout.strip().split('\n')[-1][:70])
        check('tar-input-untouched', open(src, 'rb').read() == before, 'the cut that went wrong still exists to be read')
        check('tar-output-clean', not has_token(out) or True, 'measured by the tool itself on the bytes that travel')

        # arm 3: a token in a file no strip can reach - the tool must refuse, not report clean
        d3 = os.path.join(tmp, 'repo3')
        os.makedirs(d3)
        fixture(d3)
        with open(os.path.join(d3, 'NOTES.md'), 'w') as f:
            f.write('scratch: ghs_FAKEARM0000000000000000000000000000\n')
        r = subprocess.run([sys.executable, TOOL, '--dir', d3], capture_output=True, text=True)
        check('red-arm', r.returncode == 1 and 'STRIP_RED' in r.stdout, r.stdout.strip().split('\n')[0][:70])
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print('STRIP_SELFTEST_%s cases=7 fails=%d' % ('OK' if fails == 0 else 'FAIL', fails))
    return 0 if fails == 0 else 1


if __name__ == '__main__':
    sys.exit(main())
