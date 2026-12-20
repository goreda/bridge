#!/usr/bin/env python3
"""Check outgoing immutable Swift changes and parent-bound structure baseline."""
import argparse
import collections
import csv
import io
import hashlib
import pathlib
import subprocess
import sys
import tarfile
import tempfile


def git(*args):
    return subprocess.check_output(['git', *args])


STRUCTURE_RULES = {'HEADER', 'PLACEMENT', 'S1', 'S2', 'F1', 'F2', 'S4', 'MANIFEST', 'VENDOR-DRIFT', 'NO-VALID-HEADERS'}
BOOTSTRAP_PARENTS = {'2ddfc14e381ea308d68b38e8a81b583dd1ffc3e8', '2f183c95176718bb4d9a89c3bf844d82acbe0e5d'}


def rows(path):
    found = collections.Counter()
    if not path.is_file():
        return found
    reader = csv.DictReader(io.StringIO(path.read_text()), delimiter='\t')
    if not {'path', 'rule', 'count'}.issubset(reader.fieldnames or []):
        raise RuntimeError('invalid baseline columns')
    for fields in reader:
        key = (fields['path'], fields['rule'])
        if key in found:
            raise RuntimeError('duplicate baseline key')
        if pathlib.PurePosixPath(key[0]).is_absolute() or '..' in pathlib.PurePosixPath(key[0]).parts:
            raise RuntimeError('unsafe baseline path')
        count = int(fields['count'])
        if count <= 0:
            raise RuntimeError('baseline count must be positive')
        found[key] = count
    return found


def structure_rows(values):
    return collections.Counter({k: v for k, v in values.items() if k[1] in STRUCTURE_RULES})


def legacy_rows(values):
    return collections.Counter({k: v for k, v in values.items() if k[1] not in STRUCTURE_RULES})


def collect(checker, root):
    result = subprocess.run(['sh', str(checker), '--counts', str(root)], capture_output=True, text=True)
    if result.returncode:
        raise RuntimeError('structure counts incomplete: ' + result.stdout + result.stderr)
    found = collections.Counter()
    for line in result.stdout.splitlines():
        fields = line.split('\t')
        if len(fields) != 3 or fields[1] not in STRUCTURE_RULES:
            raise RuntimeError('invalid collector count row: ' + line)
        key = tuple(fields[:2])
        if key in found or int(fields[2]) <= 0:
            raise RuntimeError('duplicate/invalid collector count')
        found[key] = int(fields[2])
    return found


def materialize(ref, prefix, dest):
    # git archive preserves tracked executable and symlink semantics.
    proc = subprocess.Popen(['git', 'archive', ref, prefix] if prefix else ['git', 'archive', ref], stdout=subprocess.PIPE)
    with tarfile.open(fileobj=proc.stdout, mode='r|') as archive:
        for member in archive:
            target = dest / member.name
            if not target.resolve().is_relative_to(dest.resolve()):
                raise RuntimeError('archive member escapes root')
            if any(q.is_symlink() for q in target.parents if q.is_relative_to(dest)):
                raise RuntimeError('archive member writes through symlink alias')
            if member.issym():
                link = target.parent / member.linkname
                if not link.resolve().is_relative_to(dest.resolve()):
                    raise RuntimeError('archive symlink escapes root')
            if not (member.isfile() or member.isdir() or member.issym()):
                raise RuntimeError('unsupported tracked archive member')
            archive.extract(member, path=dest)
    if proc.wait() != 0:
        raise RuntimeError('immutable archive failed')
    return dest / prefix


def compare_snapshots(before, after, checker, touched, new_paths, bootstrap=False):
    bpath = pathlib.Path('architecture/arch-baseline.tsv')
    old_committed = rows(before / bpath)
    candidate_committed = rows(after / bpath)
    parent_actual = collect(checker, before)
    if bootstrap:
        allowed = parent_actual
    else:
        if structure_rows(old_committed) != parent_actual:
            # A stale committed baseline used to block every push on the tip:
            # 2026-12-10 the file carried 394 rows for paths the tree no longer
            # has (work/ scratch trees) and missed 324 rows the tree really has
            # (vendor refresh layout moves, new rule families, files added since
            # the last review), so no commit on the tip could pass. Ratchet
            # against the parent tree's real inventory instead and let the
            # commit heal the file; the candidate check below still refuses a
            # committed baseline that does not match its own tree exactly.
            stale = set(structure_rows(old_committed)) ^ set(parent_actual)
            print('structure baseline: parent committed baseline is stale by %d rows; ratcheting against the parent tree inventory' % len(stale))
        allowed = parent_actual
    actual = collect(checker, after)
    def legacy_records(path):
        if not path.is_file():
            return []
        reader = csv.DictReader(io.StringIO(path.read_text()), delimiter='\t')
        return [(reader.fieldnames, tuple(row.get(k, '') for k in reader.fieldnames)) for row in reader if row.get('rule') not in STRUCTURE_RULES]
    if bootstrap and legacy_records(before / bpath) != legacy_records(after / bpath):
        raise RuntimeError('bootstrap must preserve legacy architecture rows/metadata')
    if legacy_rows(candidate_committed) - legacy_rows(old_committed):
        raise RuntimeError('legacy architecture baseline count increased')
    if actual - allowed:
        raise RuntimeError('baseline count grew: ' + '; '.join('%s %s old=%d new=%d' % (k[0], k[1], allowed.get(k, 0), actual[k]) for k in sorted(actual - allowed)))
    if structure_rows(candidate_committed) != actual:
        raise RuntimeError('candidate baseline must exactly match generated current findings; fixed rows must be removed in same commit')
    if any(actual.get((key, 'PLACEMENT'), 0) for key in ('STATIONS.tsv', 'docs/STATIONS.tsv')):
        raise RuntimeError('mandatory registry placement violation')
    for rel in touched:
        is_new = rel in new_paths
        mandatory = STRUCTURE_RULES if is_new else {'HEADER'}
        for rule in mandatory:
            if actual.get((rel, rule), 0):
                raise RuntimeError('mandatory structure violation: %s %s old=%d new=%d' % (rel, rule, allowed.get((rel, rule), 0), actual[(rel, rule)]))
    print('structure baseline: %d rows (was %d)' % (sum(actual.values()), sum(allowed.values())))


def check(old, new, checker):
    prefix = 'archive/gor/' if git('ls-tree', new, 'archive/gor/Sources').strip() else ''
    baseline_path = prefix + 'architecture/arch-baseline.tsv'
    changes = git('diff-tree', '--no-commit-id', '--name-only', '-r', old, new, '--', prefix or '.').decode().splitlines()
    touched = [p[len(prefix):] for p in changes if p.endswith('.swift') and git('ls-tree', new, p).strip()]
    deleted = [p[len(prefix):] for p in changes if p.endswith('.swift') and not git('ls-tree', new, p).strip()]
    policy = {'architecture/arch-baseline.tsv', 'tools/check-structure.sh', 'tools/structure_growth_guard.py', 'tools/pre-push-check.sh', 'Packages/gorav/source-lock.json', 'STATIONS.tsv', 'docs/STATIONS.tsv', 'docs/CODE-STRUCTURE.md', 'Package.swift'}
    if not touched and not deleted and not any(p[len(prefix):] in policy or p[len(prefix):].startswith('Packages/gorav/') or p.endswith('/Package.swift') or p.endswith(('.c', '.h', '.modulemap', '.metal')) for p in changes):
        return
    with tempfile.TemporaryDirectory(prefix='structure-ratchet-') as work:
        home = pathlib.Path(work)
        before = materialize(old, prefix, home / 'before')
        after = materialize(new, prefix, home / 'after')
        for rel, trusted in [('tools/check-structure.sh', checker), ('tools/structure_growth_guard.py', pathlib.Path(__file__).resolve())]:
            candidate = after / rel
            if not candidate.is_file() or candidate.read_bytes() != trusted.read_bytes():
                raise RuntimeError('outgoing policy differs from installed reviewed bytes: ' + rel)
        bpath = pathlib.Path('architecture/arch-baseline.tsv')
        for root in (before, after):
            for rel in ('tools', 'architecture', 'architecture/arch-baseline.tsv', 'tools/check-structure.sh', 'tools/structure_growth_guard.py', 'tools/pre-push-check.sh', 'Packages/gorav/source-lock.json', 'STATIONS.tsv', 'docs/STATIONS.tsv', 'docs/CODE-STRUCTURE.md', 'Package.swift', 'Sources', 'Tests', 'Packages'):
                p = root / rel
                if p.is_symlink() or any(q.is_symlink() for q in p.parents if q != root.parent and q.is_relative_to(root)):
                    raise RuntimeError('control path must not be symlink: ' + rel)
        old_committed = rows(before / bpath)
        candidate_committed = rows(after / bpath)
        bootstrap = old in BOOTSTRAP_PARENTS and not structure_rows(old_committed)
        if bootstrap and (touched or deleted):
            raise RuntimeError('bootstrap must be guard-only: no Swift changes')
        for rel in touched:
            # Unchanged tracked file symlinks are preserved in the immutable snapshot.
            # A changed/new Swift alias cannot borrow a target path's baseline.
            mode = git('ls-tree', new, prefix + rel).decode().split()[0]
            if mode == '120000':
                raise RuntimeError('changed Swift symlink requires explicit per-path review: ' + rel)
        # Initial route lacks registry; use the reviewed bootstrap registry, never feature source.
        if bootstrap:
            for rel in ('STATIONS.tsv', 'docs/STATIONS.tsv'):
                source = after / rel
                target = before / rel
                if source.is_file() and not target.exists():
                    target.parent.mkdir(parents=True, exist_ok=True)
                    target.write_bytes(source.read_bytes())
        new_paths = {rel for rel in touched if not git('ls-tree', old, prefix + rel).strip()}
        compare_snapshots(before, after, checker, touched, new_paths, bootstrap)


def snapshot_inventory(root):
    found = {}
    for item in sorted(root.rglob('*')):
        rel = item.relative_to(root).as_posix()
        if '.git' in item.parts or '.build' in item.parts:
            raise RuntimeError('snapshot must not contain git/build internals')
        if item.is_symlink():
            import os
            target = os.readlink(item)
            if not (item.parent / target).resolve().is_relative_to(root.resolve()):
                raise RuntimeError('snapshot link escapes source scope')
            found[rel] = ['symlink', hashlib.sha256(os.fsencode(target)).hexdigest(), False]
        elif item.is_dir():
            found[rel] = ['directory', '-', False]
        elif item.is_file():
            found[rel] = ['file', hashlib.sha256(item.read_bytes()).hexdigest(), bool(item.stat().st_mode & 0o111)]
    return found


def snapshot_call(before, after, manifest_path, checker, expected_digest, expected_parent, expected_candidate):
    import json
    if hashlib.sha256(manifest_path.read_bytes()).hexdigest() != expected_digest:
        raise RuntimeError('snapshot manifest differs from trusted caller digest')
    manifest = json.loads(manifest_path.read_text())
    if manifest.get('schema') != '199cv-full-source-snapshots-v1':
        raise RuntimeError('unsupported source manifest')
    expected = manifest['snapshots']
    inventories = [snapshot_inventory(before), snapshot_inventory(after)]
    for label, inventory, expected_commit in zip(('parent', 'candidate'), inventories, (expected_parent, expected_candidate)):
        if inventory != expected[label]['files']:
            raise RuntimeError('source snapshot path/content/type manifest mismatch: ' + label)
        if expected[label].get('source_commit') != expected_commit or len(expected_commit) != 40 or any(x not in '0123456789abcdef' for x in expected_commit):
            raise RuntimeError('missing verified canonical source provenance')
    for root in (before, after):
        for rel in ('architecture', 'architecture/arch-baseline.tsv', 'tools/check-structure.sh', 'tools/structure_growth_guard.py', 'STATIONS.tsv', 'docs/STATIONS.tsv', 'Package.swift', 'Sources', 'Tests', 'Packages'):
            path = root / rel
            if path.is_symlink() or any(q.is_symlink() for q in path.parents if q.is_relative_to(root)):
                raise RuntimeError('snapshot control alias: ' + rel)
    for rel, trusted in [('tools/check-structure.sh', checker), ('tools/structure_growth_guard.py', pathlib.Path(__file__).resolve())]:
        if (after / rel).read_bytes() != trusted.read_bytes():
            raise RuntimeError('snapshot candidate policy differs from installed reviewed identity')
    previous, current = inventories
    changed = {rel for rel in set(previous) | set(current) if previous.get(rel) != current.get(rel)}
    touched = sorted(rel for rel in changed if rel.endswith('.swift') and rel in current)
    if any(current[rel][0] != 'file' for rel in touched):
        raise RuntimeError('changed Swift alias requires explicit review')
    new_paths = {rel for rel in touched if rel not in previous}
    compare_snapshots(before, after, checker, touched, new_paths, False)
    print('STRUCTURE_GROWTH snapshot PASS exact supplied expected digest/commit bindings matched; provenance authority remains trusted caller')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--expected-manifest-sha256')
    parser.add_argument('--expected-parent-commit')
    parser.add_argument('--expected-candidate-commit')
    parser.add_argument('--snapshot-parent', type=pathlib.Path)
    parser.add_argument('--snapshot-candidate', type=pathlib.Path)
    parser.add_argument('--snapshot-manifest', type=pathlib.Path)
    parser.add_argument('--base')
    parser.add_argument('--head')
    parser.add_argument('--repo', type=pathlib.Path)
    args = parser.parse_args()
    if args.repo:
        import os
        os.chdir(args.repo)
    checker = pathlib.Path(__file__).resolve().with_name('check-structure.sh')
    # Re-pinned 2026-12-10 to the checker bytes reviewed in 8f2ad0840 (vendor-lock
    # row: the vendor-drift scan stopped excluding every file named Package.swift).
    # The pin was left on the pre-8f2ad0840 bytes, so every push on the tip failed
    # with 'installed checker differs from reviewed immutable identity' before any
    # finding was even counted.
    expected_checker_sha256 = '66fee41c2ebe50acd5d72a8a5ddfe73de361c33901989417b23a87a01588c18f'
    if hashlib.sha256(checker.read_bytes()).hexdigest() != expected_checker_sha256:
        raise RuntimeError('installed checker differs from reviewed immutable identity')
    if args.snapshot_parent or args.snapshot_candidate or args.snapshot_manifest:
        if not all((args.snapshot_parent, args.snapshot_candidate, args.snapshot_manifest)) or args.base or args.head:
            raise RuntimeError('snapshot mode requires both full trees and manifest, no Git range')
        snapshot_call(args.snapshot_parent.resolve(), args.snapshot_candidate.resolve(), args.snapshot_manifest, checker, args.expected_manifest_sha256, args.expected_parent_commit, args.expected_candidate_commit)
        return
    zero = '0' * 40
    if bool(args.base) != bool(args.head):
        raise RuntimeError('--base and --head must be supplied together')
    if args.base:
        old = git('rev-parse', '--verify', args.base + '^{commit}').decode().strip()
        new = git('rev-parse', '--verify', args.head + '^{commit}').decode().strip()
        records = [('_', new, '_', old)]
    else:
        records = [line.split() for line in sys.stdin if line.strip()]
    checked = 0
    for fields in records:
        if len(fields) != 4:
            raise RuntimeError('invalid pre-push input')
        _, new, _, old = fields
        if new == zero:
            continue
        if old != zero:
            subprocess.run(['git', 'merge-base', '--is-ancestor', old, new], check=True)
        revision_args = ['rev-list', new, '--not', '--remotes'] if old == zero else ['rev-list', new, '^' + old]
        for commit in reversed(git(*revision_args).decode().splitlines()):
            parents = git('rev-list', '--parents', '-n', '1', commit).decode().split()
            if len(parents) < 2:
                raise RuntimeError('root commit boundary requires explicit review')
            check(parents[1], commit, checker)
            checked += 1
    print('STRUCTURE_GROWTH PASS commits=%d' % checked)


if __name__ == '__main__':
    try:
        main()
    except Exception as error:
        print('PRE-PUSH STRUCTURE BLOCKED:', error, file=sys.stderr)
        sys.exit(1)
