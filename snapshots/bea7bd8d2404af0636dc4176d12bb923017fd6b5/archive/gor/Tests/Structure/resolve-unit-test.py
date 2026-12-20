#!/usr/bin/env python3
"""Standalone check of resolve_unit: no product tree, no compiler, no network.

Builds a throwaway tree that holds the three shapes a unit can have - a
standalone file, a `// MARK: - Foo` section inside a station host, and a
retired file whose bytes moved into a host named by the ledger - and asserts
that resolve() lands on the carrier for each, and raises HoleError for a name
that is nowhere.

Run: python3 Tests/Structure/resolve-unit-test.py
"""
import importlib.util
import json
import pathlib
import shutil
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent


def load_module():
    spec = importlib.util.spec_from_file_location('resolve_unit', HERE / 'resolve_unit.py')
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def build_tree(root):
    (root / 'Sources/gor/ThreeD').mkdir(parents=True)
    (root / 'Sources/gor/UI').mkdir(parents=True)
    (root / 'Tests/Structure').mkdir(parents=True)
    (root / 'Sources/gor/Flat.swift').write_text('let flat = 1\n')
    (root / 'Sources/gor/Station').mkdir(parents=True, exist_ok=True)
    (root / 'Sources/gor/Station/Moved.swift').write_text('let moved = 1\n')
    (root / 'Sources/gor/A').mkdir(parents=True, exist_ok=True)
    (root / 'Sources/gor/B').mkdir(parents=True, exist_ok=True)
    (root / 'Sources/gor/A/Dup.swift').write_text('let dupA = 1\n')
    (root / 'Sources/gor/B/Dup.swift').write_text('let dupB = 1\n')
    (root / 'Sources/gor/ThreeD/Depth.swift').write_text(
        'enum DepthGuards {\n    static let mode = 0\n}\n')
    (root / 'Sources/gor/UI/Style.swift').write_text(
        '// MARK: - PhotonFont.swift\n\nlet photonFontSize = 11\n'
        '\n// MARK: - OnlyInStyle.swift\n\nlet onlyInStyle = 1\n')
    source = HERE / 'section_source.py'
    if source.is_file():
        shutil.copy(source, root / 'Tests/Structure/section_source.py')
    ledger = {'schema': 1, 'entries': [
        {'path': 'Sources/gor/DepthGuards.swift',
         'sha256': '0' * 64,
         'replacements': {'Sources/gor/ThreeD/Depth.swift': '1' * 64},
         'note': 'folded into the ThreeD station host'},
        {'path': 'Sources/gor/PhotonFont.swift',
         'sha256': '0' * 64,
         'replacements': {'Sources/gor/UI/Style.swift#PhotonFont.swift': '2' * 64},
         'note': 'folded into the UI station host as a MARK section'},
    ]}
    (root / 'Tests/Structure/retirements.json').write_text(json.dumps(ledger, indent=1) + '\n')


def main():
    mod = load_module()
    root = pathlib.Path(tempfile.mkdtemp(prefix='resolve-unit-'))
    build_tree(root)
    checks = []
    try:
        checks.append(('standalone file resolves to itself',
                       mod.resolve(root, 'Flat.swift') == root / 'Sources/gor/Flat.swift'))
        checks.append(('retired unit resolves to its ledger carrier',
                       mod.resolve(root, 'DepthGuards.swift') == root / 'Sources/gor/ThreeD/Depth.swift'))
        if (HERE / 'section_source.py').is_file():
            checks.append(('MARK unit resolves to the station host',
                           mod.resolve(root, 'PhotonFont.swift') == root / 'Sources/gor/UI/Style.swift'))
            checks.append(('MARK unit with no ledger record resolves through section_source alone',
                           mod.resolve(root, 'OnlyInStyle.swift') == root / 'Sources/gor/UI/Style.swift'))
        else:
            print('SKIP MARK checks: section_source.py is not next to this test')
        checks.append(('retired path resolves through resolve_retired',
                       mod.resolve_retired(root, 'Sources/gor/DepthGuards.swift') == root / 'Sources/gor/ThreeD/Depth.swift'))
        try:
            mod.resolve(root, 'Nowhere.swift')
            checks.append(('unknown unit raises HoleError', False))
        except mod.HoleError:
            checks.append(('unknown unit raises HoleError', True))
        checks.append(('an indexed path that moved resolves to the file that carries the name',
                       mod.resolve_indexed(root, 'Sources/gor/Moved.swift')[:2] ==
                       (root / 'Sources/gor/Station/Moved.swift', 'moved')))
        checks.append(('a retired path resolves through its ledger carrier',
                       mod.resolve_indexed(root, 'Sources/gor/DepthGuards.swift')[:2] ==
                       (root / 'Sources/gor/ThreeD/Depth.swift', 'retired')))
        # the real-tree shape: the row's path and the record's path differ, and the record
        # is found by identity - re-looking it up by the row's path raised KeyError there.
        (root / 'Sources/gor/App').mkdir(parents=True, exist_ok=True)
        (root / 'Sources/gor/App/AppDelegate-Menu.swift').write_text('// carrier\n')
        ledger = json.loads((root / 'Tests/Structure/retirements.json').read_text())
        ledger['entries'].append({
            'path': 'Sources/gor/GorPlatformPlatformMac/IndependentDocumentRouter.swift',
            'sha256': '3' * 64,
            'replacements': {'Sources/gor/App/AppDelegate-Menu.swift#IndependentDocumentRouter.swift': '4' * 64},
            'note': 'station move, record kept at the old directory'})
        (root / 'Tests/Structure/retirements.json').write_text(json.dumps(ledger, indent=1) + '\n')
        resolved, how, entry = mod.resolve_indexed(root, 'Sources/gor/App/IndependentDocumentRouter.swift')
        checks.append(('a row matches its record by identity, not by path equality',
                       how == 'retired' and resolved == root / 'Sources/gor/App/AppDelegate-Menu.swift'
                       and entry['path'] == 'Sources/gor/GorPlatformPlatformMac/IndependentDocumentRouter.swift'))
        ledger['entries'].append({
            'path': 'Sources/gor/NoCarrier.swift',
            'sha256': '5' * 64,
            'replacements': {'Sources/gor/Absent.swift': '6' * 64},
            'note': 'carrier is not in the tree'})
        (root / 'Tests/Structure/retirements.json').write_text(json.dumps(ledger, indent=1) + '\n')
        try:
            mod.resolve_indexed(root, 'Sources/gor/NoCarrier.swift')
            checks.append(('a record whose carrier is absent raises MissingCarrier', False))
        except mod.MissingCarrier:
            checks.append(('a record whose carrier is absent raises MissingCarrier', True))
        for i in range(5):
            d = root / ('Packages/gorav/kits/expected/d%d' % i)
            d.mkdir(parents=True, exist_ok=True)
            (d / 'c01.json').write_text('{}\n')
        try:
            mod.resolve_indexed(root, 'Packages/gorav/other/c01.json')
            checks.append(('a non-Swift name carried by five files refuses too', False))
        except mod.AmbiguousError:
            checks.append(('a non-Swift name carried by five files refuses too', True))
        for label, call in (('a name carried by two files refuses instead of picking one',
                             lambda: mod.resolve(root, 'Dup.swift')),
                            ('an indexed path carried by two files refuses too',
                             lambda: mod.resolve_indexed(root, 'Sources/gor/Dup.swift'))):
            try:
                call()
                checks.append((label, False))
            except mod.AmbiguousError:
                checks.append((label, True))
    finally:
        shutil.rmtree(root, ignore_errors=True)
    bad = 0
    for label, ok in checks:
        print('%s %s' % ('PASS' if ok else 'FAIL', label))
        bad += 0 if ok else 1
    print('resolve-unit: %d/%d' % (len(checks) - bad, len(checks)))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
