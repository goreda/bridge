#!/usr/bin/env python3
"""Verify the lab-authored synthetic corpus and exact CLI contract."""
import csv
from pathlib import Path
import subprocess
import sys
import tempfile

from harness_truth import scan

HERE = Path(__file__).resolve().parent
TARGETS = {'ImaginaryWidget'}
PRODUCT = HERE / 'synthetic-product'
TESTS = HERE / 'SyntheticTests'
CLEAN = HERE / 'clean-tests'


def require(condition, description):
    if not condition:
        raise AssertionError(description)


def call(prefix, run_root, compiler, expected, rc, label):
    p = subprocess.run(prefix + ['--product-root', str(PRODUCT), '--tests-root', str(run_root),
                                  '--product-target', 'ImaginaryWidget', '--swiftc', str(compiler)],
                       cwd=HERE, capture_output=True, text=True, check=False)
    require((p.stdout, p.stderr, p.returncode) == (expected + '\n', '', rc),
            f'{label}: got {(p.stdout, p.stderr, p.returncode)!r}')
    print(f'{label}: {p.stdout.strip()} rc={p.returncode}')


def main():
    actual = {f'{root.name}/{p.as_posix()}': tags for root in (TESTS, CLEAN)
              for p, tags in scan(PRODUCT, root, TARGETS, 'synthetic-swiftc')}
    with (HERE / 'corpus.tsv').open(encoding='utf-8', newline='') as stream:
        expected = list(csv.DictReader(stream, delimiter='\t'))
    require(len(actual) == len(expected) == len({r['path'] for r in expected}), 'coverage or duplicate row')
    for row in expected:
        path, tags = row['path'], row['expected']
        want = set() if tags == 'none' else set(tags.split(','))
        require(actual.get(path) == want, f'{path}: expected {want}, got {actual.get(path)}')
        print(f'{path}\t{tags}\tPASS')
    direct = [sys.executable, 'harness_truth.py']
    call(direct, TESTS, './synthetic-swiftc',
         'HARNESS-TRUTH scanned=7 flagged=5 violations=2 report_only=2 R1=1 R2=1 R3=1 R4=1 R5=1', 1, 'mixed')
    call(direct, CLEAN, './synthetic-swiftc',
         'HARNESS-TRUTH scanned=1 flagged=0 violations=0 report_only=0 R1=0 R2=0 R3=0 R4=0 R5=0', 0, 'clean')
    # Temporary paths guarantee absence rather than assuming a filename is unused.
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        missing = root / 'missing'
        call(direct, CLEAN, missing, 'NOT_RUN reason=swiftc unavailable', 3, 'missing compiler')
        call(['/bin/sh', 'run-check.sh'], CLEAN, missing, 'NOT_RUN reason=swiftc unavailable', 3, 'wrapper')
        call(direct, missing, './synthetic-swiftc', 'NOT_RUN reason=root missing', 3, 'missing root')
        unreadable = root / 'unreadable.swift'
        unreadable.write_text('import ImaginaryWidget\n', encoding='utf-8')
        unreadable.chmod(0)
        call(direct, root, './synthetic-swiftc', 'NOT_RUN reason=test file unreadable', 3, 'unreadable file')


if __name__ == '__main__':
    main()
