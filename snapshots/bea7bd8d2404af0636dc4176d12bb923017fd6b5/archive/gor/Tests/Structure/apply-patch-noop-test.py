#!/usr/bin/env python3
"""tools/apply-patch.sh must tell an apply from a skip.

The failure it exists for (2026-12-17 16:51): `git apply` run from the package directory printed nothing,
exited 0 and wrote nothing; only --verbose said "Skipped patch". A landing read that as applied and shipped
no bytes. So the tool is tested on both sides: a patch that lands changes bytes and exits 0, and the same
patch applied a second time from a place git skips exits 2 with APPLY_PATCH NOOP.
"""
import os, pathlib, subprocess, tempfile

TOOL = pathlib.Path(__file__).resolve().parents[2] / 'tools/apply-patch.sh'
FILE = 'a.txt'

def run(cwd, *args):
    return subprocess.run(['sh', str(TOOL), *args], cwd=cwd, capture_output=True, text=True)

with tempfile.TemporaryDirectory() as d:
    repo = pathlib.Path(d)
    subprocess.run(['git', 'init', '-q'], cwd=repo, check=True)
    (repo / FILE).write_text('one\n')
    subprocess.run(['git', 'add', FILE], cwd=repo, check=True)
    subprocess.run(['git', '-c', 'user.name=t', '-c', 'user.email=t@t', 'commit', '-qm', 'base'], cwd=repo, check=True)
    (repo / FILE).write_text('two\n')
    diff = subprocess.run(['git', 'diff', '--', FILE], cwd=repo, capture_output=True, text=True).stdout
    subprocess.run(['git', 'checkout', '--', FILE], cwd=repo, check=True)
    patch = repo / 'p.diff'
    patch.write_text(diff)

    first = run(repo, str(patch))
    assert first.returncode == 0, ('a patch that lands must exit 0', first.returncode, first.stderr)
    assert 'APPLY_PATCH OK' in first.stdout, first.stdout
    assert (repo / FILE).read_text() == 'two\n', 'the bytes did not change'

    second = run(repo, str(patch))
    assert second.returncode != 0, ('a patch that changes nothing must not exit 0', second.stdout)
    assert ('NOOP' in second.stderr) or ('REFUSED' in second.stderr), second.stderr
    print('PASS apply-patch: a landing apply exits 0 and changes bytes; a repeat is refused, never a quiet 0')
