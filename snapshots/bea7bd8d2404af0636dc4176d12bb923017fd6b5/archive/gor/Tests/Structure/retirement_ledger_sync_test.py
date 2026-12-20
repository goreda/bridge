"""A commit that changes a pinned section body carries its retirement-ledger row in the same commit.

Measured: 181 of 347 replacement pins were stale on the delivery tree, because the composed
station hosts changed across many commits and nobody carried the ledger with them. The station
tests would have said so, but no workflow ran them, so the drift accumulated silently for a
week. This test makes "we will fix it later" impossible: if HEAD touches a host file that
carries pins, HEAD also has to touch Tests/Structure/retirements.json.

The rule is about the PINNED SECTION, not the file: a comment outside a pinned section must not
demand a ledger edit, or people start touching the ledger for nothing and it loses its meaning.
So for every host file HEAD changes, the pinned sections are recomputed at HEAD and at HEAD~1,
and only a real section-body difference requires the ledger in the same commit.

What it cannot see: it reads one commit, not history, so it does not audit the 181 rows that
were already stale - that is the renewal, and the station tests keep them honest afterwards.
"""
import hashlib
import importlib.util
import json
import subprocess
import sys
import tempfile
from pathlib import Path

LEDGER = 'archive/gor/Tests/Structure/retirements.json'
HOSTS_PREFIX = 'archive/gor/Sources/gor/'


def find_root(start):
    for d in [start] + list(start.parents):
        if (d / 'archive/gor/Tests/Structure/retirements.json').is_file():
            return d
    raise SystemExit('NOT_RUN: no tree above %s holds archive/gor/Tests/Structure/retirements.json' % start)


def pinned_hosts(root):
    ledger = json.loads((root / LEDGER).read_text())
    hosts = set()
    for e in ledger['entries']:
        for key in e['replacements']:
            hosts.add(HOSTS_PREFIX + key.partition('#')[0].split('Sources/gor/', 1)[-1])
    return hosts


def changed(root, rev):
    r = subprocess.run(['git', '-C', str(root), 'diff', '--name-only', rev],
                       capture_output=True, text=True)
    return set(r.stdout.split())


def section_digests(root, rel_files, rev=None):
    """{key: sha256} for every pinned key whose host is in rel_files, optionally at a revision."""
    ledger = json.loads((root / LEDGER).read_text())
    keys = [k for e in ledger['entries'] for k in e['replacements']
            if (HOSTS_PREFIX + k.partition('#')[0].split('Sources/gor/', 1)[-1]) in rel_files]
    if not keys:
        return {}
    spec = importlib.util.spec_from_file_location('ss', root / 'archive/gor/Tests/Structure/section_source.py')
    ss = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(ss)
    if rev is None:
        return {k: hashlib.sha256(ss.pinned_bytes(root / 'archive/gor', k)).hexdigest() for k in keys}
    out = {}
    with tempfile.TemporaryDirectory() as td:
        for k in keys:
            host = k.partition('#')[0]
            body = subprocess.run(['git', '-C', str(root), 'show', '%s:archive/gor/%s' % (rev, host)],
                                  capture_output=True, text=True)
            q = Path(td) / host
            q.parent.mkdir(parents=True, exist_ok=True)
            q.write_text(body.stdout)
            try:
                out[k] = hashlib.sha256(ss.pinned_bytes(Path(td), k)).hexdigest()
            except Exception:
                out[k] = None
    return out


def check(root):
    hosts = pinned_hosts(root)
    head = subprocess.run(['git', '-C', str(root), 'rev-parse', '--verify', '-q', 'HEAD~1'],
                          capture_output=True, text=True)
    if head.returncode != 0:
        return None, 'NOT_RUN: no parent commit to compare against (shallow checkout?)'
    files = changed(root, 'HEAD~1')
    touched = sorted(f for f in files if f in hosts)
    if not touched:
        return [], 'HEAD touched no pinned host (%d hosts pinned)' % len(hosts)
    now = section_digests(root, set(touched))
    before = section_digests(root, set(touched), rev='HEAD~1')
    moved = sorted(k for k in now if before.get(k) is not None and now[k] != before.get(k))
    if not moved:
        return [], 'HEAD touched %d pinned host(s); no pinned section body changed' % len(touched)
    if LEDGER in files:
        return [], 'HEAD changed %d pinned section(s) and carried the ledger' % len(moved)
    return (['HEAD changes %d pinned section body/bodies without %s: %s'
             % (len(moved), LEDGER, ', '.join(moved[:6]) + (' ...' if len(moved) > 6 else ''))],
            'HEAD moved %d pinned section(s), ledger not carried' % len(moved))


def main(argv):
    if '--self-test' in argv:
        import subprocess as sp
        import tempfile
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            (root / 'archive/gor/Tests/Structure').mkdir(parents=True)
            import shutil
            shutil.copy(Path(__file__).resolve().parent / 'section_source.py',
                        root / 'archive/gor/Tests/Structure/section_source.py')
            (root / 'archive/gor/Sources/gor/ThreeD').mkdir(parents=True)
            host = root / 'archive/gor/Sources/gor/ThreeD/Source.swift'
            host.write_text('// header\n// MARK: - Thing.swift\nlet thing = 1\n// MARK: - Other.swift\nlet other = 2\n')
            key = 'Sources/gor/ThreeD/Source.swift#Thing.swift'
            ledger = root / LEDGER
            def write_ledger(digest):
                ledger.write_text(json.dumps({'schema': 1, 'entries': [
                    {'path': 'Sources/gor/Thing.swift', 'sha256': 'x', 'replacements': {key: digest}}]}))
            write_ledger('old')
            env = {'GIT_AUTHOR_NAME': 't', 'GIT_AUTHOR_EMAIL': 't@l', 'GIT_COMMITTER_NAME': 't',
                   'GIT_COMMITTER_EMAIL': 't@l', 'PATH': '/usr/bin:/bin'}
            def run(*a):
                return sp.run(['git', '-C', str(root)] + list(a), capture_output=True, text=True, env=env)
            run('init', '-q', '-b', 'main')
            run('add', '-A'); run('commit', '-qm', 'base')
            # 1. a change inside the pinned section without the ledger is red
            host.write_text('// header\n// MARK: - Thing.swift\nlet thing = 2\n// MARK: - Other.swift\nlet other = 2\n')
            run('add', '-A'); run('commit', '-qm', 'section body only')
            bad, note = check(root)
            caught = bool(bad) and 'without' in bad[0]
            print('%s section-body commit without the ledger is caught (%s)'
                  % ('SELF-TEST PASS' if caught else 'SELF-TEST FAIL', note))
            # 2. a change outside the pinned section demands nothing
            host.write_text('// header changed\n// MARK: - Thing.swift\nlet thing = 2\n// MARK: - Other.swift\nlet other = 2\n')
            run('add', '-A'); run('commit', '-qm', 'comment outside the section')
            bad0, note0 = check(root)
            loose = not bad0
            print('%s a change outside the pinned section is clean (%s)'
                  % ('SELF-TEST PASS' if loose else 'SELF-TEST FAIL', note0))
            # 3. the same body change carried with the ledger is clean
            host.write_text('// header changed\n// MARK: - Thing.swift\nlet thing = 3\n// MARK: - Other.swift\nlet other = 2\n')
            write_ledger('new')
            run('add', '-A'); run('commit', '-qm', 'section body and ledger')
            bad2, note2 = check(root)
            clean = not bad2
            print('%s section-body commit with the ledger is clean (%s)'
                  % ('SELF-TEST PASS' if clean else 'SELF-TEST FAIL', note2))
            return 0 if caught and loose and clean else 1
    root = find_root(Path(__file__).resolve().parent)
    bad, note = check(root)
    if bad is None:
        print(note)
        return 3
    for b in bad:
        print('FAIL %s' % b)
    print('retirement-ledger-sync %s (%s)' % ('PASS' if not bad else 'FAIL', note))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
