#!/usr/bin/env python3
"""Fail closed on the exact outgoing gor commit, including non-HEAD refs."""
import hashlib, io, csv, os, subprocess, sys

CROP_PATH = {'Resources/vendor/mpv/scripts/gor-fit.lua', 'Sources/gor/Picture/CropDetector.swift', 'Sources/gor/Engine/CropProbeTransport.swift',
             'Sources/gor/Player/CropReceiptGate.swift', 'Sources/gor/Player/CropReceiptRecovery.swift', 'Sources/gor/Player/PPController.swift',
             'Sources/gor/Player/PPControllerMenuQueries.swift', 'Sources/gor/Engine/MPVCommand.swift', 'Sources/gor/App/AppDelegate.swift'}

def check(ref, remote=''):
    def git(*args):
        return subprocess.check_output(['git', *args])
    # Anchor every pathspec at the repo ROOT: relative pathspecs resolve
    # against the CWD, and from archive/gor 'archive/gor/' matched NOTHING,
    # which made the build.sh probe below a silent no-op PASS (native111:
    # conflict markers shipped past this script from a subdirectory).
    root = git('rev-parse', '--show-toplevel').decode().strip()
    prefix = 'archive/gor/'
    files = git('-C', root, 'ls-tree', '-r', '--name-only', ref, prefix).decode().splitlines()
    if prefix + 'build.sh' not in files:
        return
    manifest = git('show', ref + ':' + prefix + 'architecture/delivery.tsv').decode()
    # Fail CLOSED with a named error on unresolved merge conflict markers:
    # as TSV rows they used to die later as an opaque git exit 128.
    for lineno, line in enumerate(manifest.splitlines(), 1):
        if line.startswith(('<<<<<<<', '=======', '>>>>>>>')):
            raise RuntimeError('conflict marker in delivery.tsv line %d: %s' % (lineno, line[:40]))
    rows = list(csv.DictReader(io.StringIO(manifest), delimiter='\t'))
    listed = set()
    for row in rows:
        name = prefix + row['path']; listed.add(name)
        blob = git('show', ref + ':' + name)
        if hashlib.sha256(blob).hexdigest() != row['sha256']:
            raise RuntimeError('stale delivery checksum: ' + name)
        mode = git('-C', root, 'ls-tree', ref, name).decode().split()[0]
        if bool(int(mode, 8) & 0o111) != bool(int(row['mode'], 8) & 0o111):
            raise RuntimeError('stale delivery mode: ' + name)
    for name in files:
        rel = name[len(prefix):]
        if '__pycache__' in rel or rel.endswith('.pyc'): continue
        if (rel.startswith(('Sources/', 'tools/', 'Tests/', 'Resources/')) or rel in ('build.sh', 'Package.swift')) and name not in listed:
            raise RuntimeError('missing delivery row: ' + name)
    print('pre-push delivery PASS', ref, len(rows), 'rows')
    # Crop path gate: a push that changes the crop detect/apply/window-fit path must pass the crop guard test on the pushed tree.
    if remote and set(remote) != {'0'}:
        try: changed = git('-C', root, 'diff', '--name-only', remote, ref, '--', prefix).decode().splitlines()
        except subprocess.CalledProcessError: changed = [prefix + 'Sources/gor/Player/PPController.swift']   # unknown remote: assume touched
        touched = [c for c in changed if c[len(prefix):] in CROP_PATH]
        if touched:
            import tempfile, tarfile
            with tempfile.TemporaryDirectory() as tmp:
                tar = subprocess.run(['git', '-C', root, 'archive', ref, prefix + 'Sources', prefix + 'Resources/vendor/mpv/scripts', prefix + 'Tests/Structure'], capture_output=True, check=True).stdout
                tarfile.open(fileobj=io.BytesIO(tar)).extractall(tmp)
                t = os.path.join(tmp, prefix, 'Tests/Structure/crop-window-fit-guard-test.py')
                if not os.path.exists(t): raise RuntimeError('crop path touched (%s) but Tests/Structure/crop-window-fit-guard-test.py is missing' % touched[0])
                r = subprocess.run([sys.executable, t, os.path.join(tmp, prefix)], capture_output=True, text=True)
                if r.returncode != 0: raise RuntimeError('crop path touched (%s): crop-window-fit-guard-test failed:\n%s' % (touched[0], (r.stdout + r.stderr).rstrip()))
                print('crop path gate PASS', len(touched), 'crop files changed;', r.stdout.strip()[:80])
    # Source gate (tools/push_gate.py): updater compatibility + symbol resolution; only NEW findings versus the remote tip fail.
    gate = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'push_gate.py')
    r = subprocess.run([sys.executable, gate, ref, remote], capture_output=True, text=True)
    sys.stdout.write(r.stdout)
    if r.returncode != 0:
        raise RuntimeError('push gate failed:\n' + r.stderr.rstrip())

PATCH_CHECK = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'verify-patch-base.py')

def patch_check(patch, ref, root=None):
    """Gate a landing patch on the bytes it was cut against: tools/verify-patch-base.py."""
    if root is None:
        root = subprocess.check_output(['git', 'rev-parse', '--show-toplevel']).decode().strip()
    r = subprocess.run([sys.executable, PATCH_CHECK, '--patch', patch, '--repo', root, '--ref', ref],
                       capture_output=True, text=True)
    sys.stdout.write(r.stdout)
    if r.returncode != 0:
        raise RuntimeError('patch base check failed:\n' + r.stderr.rstrip())

if __name__ == '__main__':
    try:
        args = sys.argv[1:]
        patch = ''
        if '--patch' in args:
            index = args.index('--patch')
            patch = args[index + 1]
            del args[index:index + 2]
        pairs = [(a, '') for a in args]
        if not pairs:
            pairs = [(l.split()[1], l.split()[3]) for l in sys.stdin if len(l.split()) == 4 and set(l.split()[1]) != {'0'}]
        for ref, remote in sorted(set(pairs)):
            if patch:
                patch_check(patch, ref)
            check(ref, remote)
    except Exception as error:
        print('PRE-PUSH BLOCKED:', error, file=sys.stderr)
        sys.exit(1)
