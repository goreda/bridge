#!/usr/bin/env python3
"""Receipt-driven cleanup for the installed gorav vendor payload (Packages/gorav).

The build.sh overlay install adds and changes files but never deletes, so files
from an older vendor layout stay behind and break the compile (stale duplicate
types, unknown extra build inputs). This tool removes exactly the files under
Packages/gorav that are NOT in the freshly installed payload manifest
(source-lock.json "files"), keeping:
  - source-lock.json itself
  - the p27 protected paths (same list as tools/sync-gorav-vendor.py)
  - anything marked preserved_local in the manifest
Deletions are fail-closed and rollback-compatible: every removed file is first
backed up into --backup-dir with a "deleted" row in changes.txt, the same
contract --rollback already restores. A missing source-lock.json means an old
payload shape: nothing is keyable, so nothing is removed (exit 0 with a note).
An unreadable or manifest-inconsistent lock stops the install loudly (exit 1)
instead of silently leaving a stale tree.
"""
import argparse, json, shutil, subprocess, sys
from pathlib import Path

def tracked_by_git(root):
    """Repository-relative paths git tracks under Packages/gorav, or None when this tree is not a repository.

    A tracked file is the tree's own source, never a stale payload leftover: the payload manifest describes what
    the vendor sync wrote, while a file the repository carries was reviewed and delivered by whoever added it. The
    owner's 2026-12-12 gate run is the case in point - Packages/gorav/Tests/OpenIntentClassification/README.md and
    Packages/gorav/Tests/parity/README.md are tracked source, absent from the payload manifest, and this tool
    called both stale. On an installed tree there is no repository to ask, which is why the delivered record is
    consulted as well.
    """
    try:
        result = subprocess.run(['git', '-C', str(root), 'ls-files', '-z', '--', 'Packages/gorav'],
                                capture_output=True, check=False)
    except OSError:
        return None
    if result.returncode != 0:
        return None
    return {path for path in result.stdout.decode('utf-8', 'replace').split('\0') if path}


def delivered_paths(root):
    """Every path a delivered record on this tree carries, mapped to the record that carries it.

    Two records can exist: the installer's own list (.gor-installed-files.txt) and
    architecture/delivery.tsv. The gate reads the installer's list first, so this cleanup uses the
    same resolver (tools/test_gate_manifest.py) and then unions in delivery.tsv: a path EITHER
    record calls delivered is never removed here. The provenance preflight compares the installed
    tree against the delivered commit and refuses when a delivered file is missing, so a deletion
    this tool makes comes back as a provenance refusal two steps later. On the owner's 2026-12-12
    run it deleted two delivered READMEs that the installed list carried and the payload manifest
    did not, and the preflight refused the run: one fault, two symptoms, reported as two.
    Returns None when the gate's resolver cannot be read at all: then nothing may be removed.
    """
    paths = {}
    try:
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        import test_gate_manifest
        gate = test_gate_manifest.delivered_paths(root)
        if gate:
            source = test_gate_manifest.delivered_source(root)
            for path in gate:
                paths[path] = source
    except Exception as error:
        print('vendor cleanup: the delivered record the gate reads is unavailable (%s); nothing removed'
              % error, file=sys.stderr)
        return None
    record = root / 'architecture/delivery.tsv'
    if record.is_file():
        with record.open() as handle:
            next(handle, None)
            for line in handle:
                path = line.split('\t')[0]
                if path:
                    paths.setdefault(path, 'architecture/delivery.tsv')
    return paths


PROTECTED = (
    'Sources/GorAVMacShell/FrameTap.swift',
    'Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift',
    'Sources/GorAVMacShell/ShellFrameSource.swift',
)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--root', type=Path, required=True, help='project root containing Packages/gorav')
    ap.add_argument('--backup-dir', type=Path, required=True, help='rollback backup dir (changes.txt contract)')
    ap.add_argument('--dry-run', action='store_true', help='report what would be removed; remove nothing')
    a = ap.parse_args()
    vendor = a.root / 'Packages/gorav'
    lock_path = vendor / 'source-lock.json'
    if not vendor.is_dir():
        print('vendor cleanup: no Packages/gorav; nothing to do')
        return 0
    if not lock_path.is_file():
        print('vendor cleanup: no source-lock.json; old payload shape, nothing removed')
        return 0
    try:
        lock = json.loads(lock_path.read_text())
        keep = set(lock['files'])
        keep.update(lock.get('preserved_local', {}).get('files', {}))
    except (ValueError, KeyError, TypeError) as e:
        print('vendor cleanup: unreadable source-lock.json (%s); refusing to touch the tree' % e, file=sys.stderr)
        return 1
    keep.add('source-lock.json')
    keep.update(PROTECTED)
    # A delivered file is never stale. The lock describes the vendor payload; a delivered record
    # describes the tree. When the two disagree the record wins, because deleting a delivered file
    # breaks the install's own integrity check on the very next run: the owner's 2026-12-11 13:09 run
    # removed 13 delivered Packages/gorav test runners this way, and the 2026-12-12 run removed two
    # delivered READMEs and was then refused by the provenance preflight.
    records = delivered_paths(a.root)
    if records is None:
        return 1
    if not records:
        print('vendor cleanup: no delivered record on this tree (.gor-installed-files.txt or '
              'architecture/delivery.tsv); the payload manifest is the only authority this run')
    tracked = tracked_by_git(a.root)
    kept_by_record = 0
    kept_by_git = 0
    stale = []
    for f in sorted(vendor.rglob('*')):
        if not f.is_file() or f.is_symlink():
            continue
        rel = f.relative_to(vendor).as_posix()
        rel_key = ('Packages/gorav/' + rel)
        if rel in keep:
            continue
        if tracked is not None and rel_key in tracked:
            kept_by_git += 1
            print('  kept %s: the repository tracks it, so it is source and not stale payload' % rel_key)
            continue
        if rel_key in records:
            kept_by_record += 1
            print('  kept %s: %s lists it as delivered' % (rel_key, records[rel_key]))
            continue
        stale.append((rel_key, f))
    if a.dry_run:
        print('vendor cleanup: dry run; would_remove=%d%s' % (len(stale), '' if not (kept_by_record or kept_by_git) else '; kept %d delivered, %d tracked' % (kept_by_record, kept_by_git)))
        for rel_key, _ in stale:
            print('  would delete %s' % rel_key)
        return 0
    if not stale:
        print('vendor cleanup: payload matches manifest (%d files); nothing stale%s'
              % (len(keep), '' if not (kept_by_record or kept_by_git) else '; kept %d delivered, %d tracked' % (kept_by_record, kept_by_git)))
        return 0
    a.backup_dir.mkdir(parents=True, exist_ok=True)
    changes = a.backup_dir / 'changes.txt'
    with changes.open('a') as ch:
        for rel_key, f in stale:
            dst = a.backup_dir / rel_key
            dst.parent.mkdir(parents=True, exist_ok=True)
            try:
                shutil.copy2(f, dst)
            except OSError as e:
                print('vendor cleanup: backup failed for %s (%s); nothing removed' % (rel_key, e), file=sys.stderr)
                return 1
            ch.write('deleted\t%s\n' % rel_key)
    for rel_key, f in stale:
        try:
            f.unlink()
        except OSError as e:
            print('vendor cleanup: removal failed for %s (%s); backup intact at %s' % (rel_key, e, a.backup_dir), file=sys.stderr)
            return 1
    print('vendor cleanup: removed %d stale file(s) not in the payload manifest; backups in %s%s'
          % (len(stale), a.backup_dir,
             '' if not (kept_by_record or kept_by_git) else '; kept %d delivered, %d tracked' % (kept_by_record, kept_by_git)))
    for rel_key, _ in stale:
        print('  deleted %s' % rel_key)
    return 0


if __name__ == '__main__':
    sys.exit(main())
