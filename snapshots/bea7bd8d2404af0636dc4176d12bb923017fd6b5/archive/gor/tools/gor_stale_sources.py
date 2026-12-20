#!/usr/bin/env python3
"""Move files the delivered tree no longer has out of the build.

The update copies files in but never removes one (build.sh: the delivered tree is a code-only overlay
and its deletion class is disabled), so a file that was merged into another, moved or dropped stays in
the project for good. Under Sources/gor that defines a type twice ("'X' is ambiguous for type lookup").
Under Tests/, tools/, scripts/, Packages/, docs/ and the rest of the delivered code it is worse than
noise: the architecture scanner enumerates a product file the record does not list as an inventory row
(tools/architecture.py:108 tracked(), :147 kind()), that row has no policy row, and every run after the
delivery that dropped it reports it as an unreviewed row.

architecture/manifest.tsv lists every delivered file (14137 rows on the 2026-12-10 delivery);
architecture/delivery.tsv only carries the deployed subset (2602), so a file outside Sources/gor can be
delivered and still have no delivery row. A file under a swept tree that is in neither record is renamed
into .gor-backups/stale-sources-<time>/, one line per file, and the run ends with one install-state line
that carries how many files moved, how many bytes they took, and how much .gor-backups now holds in total
and in how many runs. That line is the only place the accumulation is visible, because nothing under
.gor-backups is ever deleted, pruned or compressed here - pruning is deletion, and deletion is the owner's
gate, not a build step's. The directory is skipped by the sweep, so a backup can never be swept again.

One build moves at most MAX_MOVE files. A delivery drops a handful, and a large refactor a few dozen; a
count past that ceiling means the record and the tree disagree at a scale that is far more likely a
truncated or wrong record than a real drop, and moving hundreds of files out of a build is not something
to do quietly. Past the ceiling nothing is moved and the run says so for the owner to decide.
Prints and exits 0 always (a build step that only prints).

A file newer than the record is left alone: it cannot be a file the record dropped, it is something
written on this machine after the record was emitted (a local edit or a new test), and moving it would
take the owner's own work out of the build.

Swept: Sources, Packages, Tests, tools, scripts, architecture, docs, plan, selftest-fixtures.
Not swept, deliberately: Resources/ and models/ (vendor models and fixtures are delivered out of band and
are too large to be captured to the branch, so a local file there is not proof of a stale delivery),
architecture/standalone-dumps/ (the scanner's own output), any vendor/ or whisper-cpp-src/ tree,
__pycache__, *.pyc, .build, .git, and anything named .gor-* (runtime state). The records themselves
(architecture/manifest.tsv, architecture/delivery.tsv) are never moved.
Nothing happens when manifest.tsv looks incomplete (fewer than 500 rows or no App/AppDelegate.swift row).
usage: gor_stale_sources.py <project root>
"""
import os, sys, time

SWEEP = ('Sources', 'Packages', 'Tests', 'tools', 'scripts', 'architecture', 'docs', 'plan', 'selftest-fixtures')
SKIP_PARTS = {'__pycache__', '.build', '.git', '.gor-backups', 'vendor', 'whisper-cpp-src', 'standalone-dumps'}
RECORDS = ('architecture/manifest.tsv', 'architecture/delivery.tsv')
NEWER_MARGIN = 60
# A delivery drops a handful of files and a large refactor a few dozen. Past this, the record and the
# tree disagree at a scale that is more likely a bad record read than a real drop, so the run stops.
MAX_MOVE = 50


def skipped(rel):
    parts = rel.split('/')
    if rel in RECORDS or any(part in SKIP_PARTS for part in parts):
        return True
    return parts[-1].startswith('.gor-') or parts[-1].endswith('.pyc')


def record(root):
    for name in RECORDS:
        path = os.path.join(root, *name.split('/'))
        if os.path.isfile(path):
            rows = {line.split('\t')[0] for line in open(path, encoding='utf-8').read().splitlines()[1:]}
            return rows, path
    return None, None


def stale(root):
    rows, record_path = record(root)
    if rows is None:
        return None
    if len(rows) < 500 or 'Sources/gor/App/AppDelegate.swift' not in rows:
        return None
    record_time = os.path.getmtime(record_path)
    out = []
    for top in SWEEP:
        base = os.path.join(root, top)
        if not os.path.isdir(base):
            continue
        for directory, _, files in os.walk(base):
            for name in files:
                full = os.path.join(directory, name)
                if os.path.islink(full) or not os.path.isfile(full):
                    continue
                if os.path.getmtime(full) >= record_time - NEWER_MARGIN:
                    continue
                rel = os.path.relpath(full, root).replace(os.sep, '/')
                if not skipped(rel) and rel not in rows:
                    out.append(rel)
    return sorted(out)


def backups_state(root):
    """What .gor-backups holds now: total bytes and how many runs it has accumulated."""
    base = os.path.join(root, '.gor-backups')
    total = 0
    runs = 0
    if os.path.isdir(base):
        runs = len([name for name in os.listdir(base) if os.path.isdir(os.path.join(base, name))])
        for directory, _, files in os.walk(base):
            for name in files:
                try:
                    total += os.path.getsize(os.path.join(directory, name))
                except OSError:
                    pass
    return total, runs


def install_state(verdict, moved, candidates, moved_bytes, root):
    total, runs = backups_state(root)
    return ('install-state: stale-sources verdict=' + verdict
            + ' moved=' + str(moved) + ' candidates=' + str(candidates)
            + ' moved_bytes=' + str(moved_bytes)
            + ' backups_bytes=' + str(total) + ' backups_runs=' + str(runs))


def main(root):
    root = os.path.realpath(root)
    files = stale(root)
    if files is None:
        print('stale sources: delivery record missing or incomplete, nothing moved')
        print(install_state('record-incomplete', 0, 0, 0, root))
        return 0
    if len(files) > MAX_MOVE:
        print('stale sources: ' + str(len(files)) + ' file(s) are in neither record, past the ' + str(MAX_MOVE)
              + '-file ceiling for one build, so nothing was moved and this is the owner\'s call')
        print(install_state('over-ceiling', 0, len(files), 0, root))
        return 0
    if not files:
        print(install_state('clean', 0, 0, 0, root))
        return 0
    dest = os.path.join(root, '.gor-backups', 'stale-sources-' + time.strftime('%Y%m%d-%H%M%S'))
    moved = 0
    moved_bytes = 0
    for rel in files:
        target = os.path.join(dest, rel)
        try:
            size = os.path.getsize(os.path.join(root, rel))
            os.makedirs(os.path.dirname(target), exist_ok=True)
            os.rename(os.path.join(root, rel), target)
            moved += 1
            moved_bytes += size
            print('stale source moved out of the build: ' + rel)
        except OSError as error:
            print('stale source NOT moved (' + str(error) + '): ' + rel)
    print('stale sources: ' + str(moved) + ' of ' + str(len(files)) + ' file(s) the delivery record does not list moved to '
          + os.path.relpath(dest, root))
    print(install_state('moved', moved, len(files), moved_bytes, root))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1]) if len(sys.argv) == 2 else 2)
