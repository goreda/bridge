#!/usr/bin/env python3
"""Test-gate coverage manifest for the gor selftest.

build.sh's selftest runs a fixed set of suites and, until now, said nothing about the
rest of Tests/. A sentence like "full run.py passed" therefore described a corner of the
tree without saying so. This tool states what the gate actually runs, derived from
build.sh itself, so the statement cannot drift away from the gate.

The definition, stated here so the numbers can be rebuilt from the tree by anyone:

  test file   any file under Tests/ whose name matches *_test.py, test_*.py, *_test.swift
              or *Tests.swift, at any depth. The union of both naming conventions, because
              a file called test_foo.py is a test by any reasonable reading, while counting
              every .swift under Tests/ would overstate it.
  suite       a directory at depth 1 under Tests/
  runner      an entry point directly inside that suite: run.py, run.sh, selftest.sh, check.py,
              main.swift, or any *_gate.py. A suite whose entry point carries another name says so
              in a one-line suite.entry file naming it. Helper files such as mutants.py are not
              entry points and never count.

Gate state is three-way, and the column never lets a reader infer that a listed suite can
fail the build:

  VERDICT     build.sh turns the suite's outcome into PASS/FAIL (st_pass on the line);
              the verdict label is recorded, not the line number, so an unrelated edit
              above the gate does not look like drift
  FINDING     build.sh runs it, but the outcome becomes an st_note or an
              _gor_update_finding row; it cannot fail the run
  NOT_NAMED   build.sh never runs it as a test: it names the suite for another purpose,
              or the suite has a runner that build.sh never names, or it has test files
              and no runner, or neither

The manifest carries no timestamp and no filesystem-order dependence, so regenerating it on
an unchanged tree produces identical bytes, and --check fails when the committed file and
the tree disagree. A suite being ungated is recorded, not enforced; drift is enforced.

The gate measures the delivered set, because an installed tree is not a checkout. build.sh
overlays the delivery onto the app's tree and retires nothing without retire.tsv, and a
partial overlay retires nothing either, so the installed tree keeps every test file any
earlier overlay installed. Counting those as drift made a correct delivery fail on the
owner's machine (250 suites / 593 test files installed against 246 / 584 delivered) while
the same manifest verified on a clean checkout. So: delivered paths are counted, files
present but not delivered are printed as one non-blocking finding with their paths, and
drift inside the delivered set still fails. On a delivery checkout every path is delivered,
so the two readings are the same file byte for byte.

What "delivered" means on a given tree, in order: the installer's own list
(.gor-installed-files.txt, written by build.sh at the end of a full install and ending with
its own count, which is checked here) describes the tree that was installed; a checkout has
no such list and answers from architecture/delivery.tsv instead. Neither is present, and
the tool cannot say what was delivered, so it counts the whole tree as it always did.

The limit of that, stated here so nobody reads an installed green as a checkout green: the
installed list is the installation's record, not the delivery's, so a file the installation
skipped never appears on that branch at all. What is covered is the installed-and-then-
removed shape, which is the shape the owner's machine had. Covering skip-at-install needs
architecture/delivery.tsv reachable on the installed tree, and it is not: the record does
not list itself, so the overlay never installs it.

Usage:
  tools/test_gate_manifest.py --root . --write    regenerate architecture/test-gate.tsv
  tools/test_gate_manifest.py --root . --check    print coverage, exit 1 on drift
  tools/test_gate_manifest.py --root .            print coverage only
"""

import argparse
import collections
import csv
import io
import re
import sys
from pathlib import Path

MANIFEST = 'architecture/test-gate.tsv'
DELIVERY = 'architecture/delivery.tsv'
INSTALLED_LIST = '.gor-installed-files.txt'
COLUMNS = ['suite', 'gate', 'test_files', 'runner', 'verdict', 'reason']
TEST_PATTERNS = (r'_test\.py$', r'^test_.*\.py$', r'_test\.swift$', r'Tests\.swift$')
RUNNERS = {'run.py', 'run.sh', 'selftest.sh', 'check.py', 'main.swift'}
ENTRY_FILE = 'suite.entry'
CITE = re.compile(r'Tests/([A-Za-z0-9_.+-]+)/')
VERDICT = re.compile(r'st_pass ([A-Za-z0-9_.+-]+)')
RULE = ('rule: test file = *_test.py, test_*.py, *_test.swift or *Tests.swift at any depth; '
        'suite = depth-1 directory under Tests/; runner = run.py, run.sh, selftest.sh, check.py, '
        'main.swift or *_gate.py directly in the suite, or the file a suite.entry names')


def is_runner(name):
    return name in RUNNERS or name.endswith('_gate.py')


def is_test(name):
    return any(re.search(pattern, name) for pattern in TEST_PATTERNS)


def classify(lines, index):
    """(kind, label) for the build.sh call on this line: verdict, finding, other."""
    verdict = VERDICT.search(lines[index])
    if verdict:
        return 'verdict', verdict.group(1)
    window = lines[index:index + 3]
    if any('st_note' in line for line in window):
        return 'finding', 'st_note'
    if any('_gor_update_finding' in line for line in window):
        return 'finding', '_gor_update_finding'
    return 'other', ''


def build_sites(build_sh):
    """suite -> [(kind, label)] for every build.sh line that names Tests/<suite>/."""
    sites = collections.defaultdict(list)
    if not build_sh.is_file():
        return sites
    lines = build_sh.read_text(errors='replace').split('\n')
    for index, line in enumerate(lines):
        for suite in sorted(set(CITE.findall(line))):
            sites[suite].append(classify(lines, index))
    return sites


def installed_list(root):
    """Paths from build.sh's own delivered-file list, or None when it is absent or unreadable.

    The list ends with "# end <count>". A truncated list fails that check and is not used: a
    half-written file would otherwise look like a delivery that dropped whatever the tail
    happened to hold.
    """
    record = root / INSTALLED_LIST
    if not record.is_file():
        return None
    lines = record.read_text(errors='replace').split('\n')
    paths = [line for line in lines if line.strip() and not line.startswith('#')]
    end = [line for line in lines if line.strip()][-1:]
    if end != ['# end %d' % len(paths)]:
        return None
    return set(paths) or None


def delivered_paths(root):
    """The paths this tree received, or None when this tree cannot say what was delivered."""
    installed = installed_list(root)
    if installed is not None:
        return installed
    record = root / DELIVERY
    if not record.is_file():
        return None
    paths = set()
    for line in record.read_text(errors='replace').split('\n')[1:]:
        if line.strip():
            paths.add(line.split('\t')[0])
    return paths or None


def delivered_source(root):
    """Which record told this tree what it delivered, in words a log line can carry."""
    if installed_list(root) is not None:
        return 'installed list %s (what the installer wrote down)' % INSTALLED_LIST
    if (root / DELIVERY).is_file():
        return 'delivery record %s (this tree is a checkout)' % DELIVERY
    return 'no record: every path on this tree counts, so an installed leftover counts as drift'


def missing_on_disk(root, delivered):
    """Paths the record says were delivered that are not on this tree."""
    if delivered is None:
        return []
    return [path for path in sorted(delivered) if not (root / path).is_file()]


def row_map(text):
    reader = csv.DictReader(io.StringIO(text), delimiter='\t')
    return {row['suite']: row for row in reader if row.get('suite')}


def drift_lines(committed, expected):
    """Every difference between the committed manifest and this tree, each named with its source.

    "DRIFT" alone was the whole message until now, and on the owner's 2026-12-11 tree it named
    neither the suite nor the side the difference came from: a manifest describing an older
    delivery and an installed tree carrying files no delivery ever had produced the same word.
    """
    old, new = row_map(committed), row_map(expected)
    out = []
    for suite in sorted(set(new) - set(old)):
        out.append('  on this tree, not in the manifest: %s (gate %s, %s test files)'
                   % (suite, new[suite]['gate'], new[suite]['test_files']))
    for suite in sorted(set(old) - set(new)):
        out.append('  in the manifest, not on this tree: %s (gate %s, %s test files)'
                   % (suite, old[suite]['gate'], old[suite]['test_files']))
    for suite in sorted(set(old) & set(new)):
        for column in COLUMNS[1:]:
            if old[suite].get(column) != new[suite].get(column):
                out.append('  differs: %s %s: manifest %r, this tree %r'
                           % (suite, column, old[suite].get(column), new[suite].get(column)))
    return out


def undelivered(root, delivered):
    """(suite dirs, test files) on this tree that the delivery record does not carry."""
    if delivered is None:
        return [], []
    tests = root / 'Tests'
    if not tests.is_dir():
        return [], []
    extra_suites = ['Tests/%s/' % entry.name for entry in sorted(tests.iterdir())
                    if entry.is_dir()
                    and not any(path.startswith('Tests/%s/' % entry.name)
                                for path in delivered)]
    extra_files = []
    for path in sorted(tests.rglob('*')):
        if not path.is_file() or '__pycache__' in path.parts or not is_test(path.name):
            continue
        relative = path.relative_to(root).as_posix()
        if relative not in delivered:
            extra_files.append(relative)
    return extra_suites, extra_files


def suite_rows(root, delivered=None):
    tests = root / 'Tests'
    if not tests.is_dir():
        raise SystemExit('test_gate_manifest: no Tests/ under %s' % root)
    sites = build_sites(root / 'build.sh')
    delivered_suites = set()
    if delivered is not None:
        delivered_suites = {path.split('/')[1] for path in delivered
                            if path.startswith('Tests/') and path.count('/') > 1}
    rows = []
    for suite in sorted(entry.name for entry in tests.iterdir() if entry.is_dir()):
        if delivered is not None and suite not in delivered_suites:
            continue
        base = tests / suite
        files = [path for path in sorted(base.rglob('*'))
                 if path.is_file() and '__pycache__' not in path.parts]
        if delivered is not None:
            files = [path for path in files
                     if path.relative_to(root).as_posix() in delivered]
        test_files = sum(1 for path in files if is_test(path.name))
        runners = [path.relative_to(root).as_posix()
                   for path in sorted(base.iterdir()) if path.is_file() and is_runner(path.name)]
        entry = base / ENTRY_FILE
        if entry.is_file():
            named = next((line.strip() for line in entry.read_text(errors='replace').split('\n')
                          if line.strip() and not line.strip().startswith('#')), '')
            if named and (base / named).is_file():
                runners = [(base / named).relative_to(root).as_posix()]
        if delivered is not None:
            runners = [name for name in runners if name in delivered]
        cited = sites.get(suite, [])
        labels = [label for kind, label in cited if kind == 'verdict']
        shapes = {label for kind, label in cited if kind == 'finding'}
        if labels:
            gate, reason = 'VERDICT', 'verdict: ' + ','.join(labels)
        elif shapes:
            gate = 'FINDING'
            reason = ('st_note only: cannot fail the run' if 'st_note' in shapes
                      else '_gor_update_finding row: cannot fail the run')
        elif cited:
            gate, reason = 'NOT_NAMED', 'reference: build.sh names the suite, not as a test'
        elif runners:
            gate, reason = 'NOT_NAMED', 'runner_not_called: build.sh never names this suite'
        elif test_files:
            gate, reason = 'NOT_NAMED', 'no_runner: test files, no runner file'
        else:
            gate, reason = 'NOT_NAMED', 'no_tests: neither a runner nor a test file'
        rows.append({'suite': suite, 'gate': gate, 'test_files': str(test_files),
                     'runner': ','.join(runners) or '-',
                     'verdict': ','.join(labels) or '-', 'reason': reason})
    return rows


def render(rows):
    buffer = io.StringIO()
    writer = csv.DictWriter(buffer, fieldnames=COLUMNS, delimiter='\t', lineterminator='\n')
    writer.writeheader()
    writer.writerows(rows)
    return buffer.getvalue()


def summary(rows):
    counts = collections.Counter(row['gate'] for row in rows)
    files = sum(int(row['test_files']) for row in rows)
    return ('test gate: %d suites, %d test files, %d verdicts, %d findings, %d not named'
            % (len(rows), files, counts.get('VERDICT', 0), counts.get('FINDING', 0),
               counts.get('NOT_NAMED', 0)))


def main(argv=None):
    parser = argparse.ArgumentParser(description='State what the gor selftest gate covers.')
    parser.add_argument('--root', default='.', help='gor project root (default: .)')
    group = parser.add_mutually_exclusive_group()
    group.add_argument('--write', action='store_true', help='regenerate %s' % MANIFEST)
    group.add_argument('--check', action='store_true',
                       help='exit 1 when %s does not match the tree' % MANIFEST)
    args = parser.parse_args(argv)
    root = Path(args.root).resolve()
    delivered = delivered_paths(root)
    rows = suite_rows(root, delivered)
    text = render(rows)
    target = root / MANIFEST
    print(summary(rows))
    print(RULE)
    extra_suites, extra_files = undelivered(root, delivered)
    if extra_suites or extra_files:
        print('installed, not delivered (not compared, the record does not carry them): '
              '%d suites, %d files' % (len(extra_suites), len(extra_files)))
        for suite in extra_suites:
            print('  %s' % suite)
        for name in extra_files:
            print('  %s' % name)
    if args.write:
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text)
        print('test gate manifest written: %s (%d rows)' % (MANIFEST, len(rows)))
        return 0
    if not target.is_file():
        print('test gate manifest DRIFT: %s is missing; regenerate with --write' % MANIFEST)
        return 1
    if target.read_text() != text:
        print('test gate manifest DRIFT: %s does not match the tree; regenerate with --write'
              % MANIFEST)
        print('  delivered record used here: %s' % delivered_source(root))
        for line in drift_lines(target.read_text(), text):
            print(line)
        missing = missing_on_disk(root, delivered)
        if missing:
            print('  delivered but not on this tree: %d path(s); the record says they were '
                  'delivered, so the install dropped them' % len(missing))
            for name in missing[:10]:
                print('  %s' % name)
            if len(missing) > 10:
                print('  ... %d more' % (len(missing) - 10))
        return 1
    if args.check:
        print('test gate manifest verified: %s (%d rows)' % (MANIFEST, len(rows)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
