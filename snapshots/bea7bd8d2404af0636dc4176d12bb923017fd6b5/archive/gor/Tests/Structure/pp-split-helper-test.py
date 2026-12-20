#!/usr/bin/env python3
"""The PPController split manifest describes this tree, and rebuilding from it is byte-exact.

Since 2026-12-17 10:39 the parts are not committed: the manifest records the file's preamble and one
line range per part, and the file itself is the tree. So this test asserts three things about the
ranges rather than about part files, and every mutant must turn one of them RED:

  1. every file the manifest names is in this tree;
  2. rebuilding preamble + the recorded ranges reproduces that file byte for byte, and the recorded
     sha256 is the file's sha256;
  3. the ranges tile the file exactly - ascending, non-overlapping, and together with the preamble
     covering every line - so a block added to the file without the manifest knowing leaves a line
     no range covers, and a silent new split cannot pass.

Tests/Structure/pp_split_verify.py is the delivery gate for the same manifest; this is the wider
check that also catches a file the manifest names but the tree dropped, and ranges that no longer
tile.
"""
import hashlib, json, pathlib, shutil, sys, tempfile

R = pathlib.Path(__file__).resolve().parents[2]
MANIFEST = 'Tests/Structure/pp-split-manifest.json'
SOURCES = 'Sources/gor'


def rebuild(entry, lines):
    out = list(entry['preamble'])
    for part in entry['parts']:
        body = lines[part['start']:part['start'] + part['body_lines']]
        if len(body) != part['body_lines']:
            raise AssertionError('%s: %d body lines recorded, %d present'
                                 % (part['file'], part['body_lines'], len(body)))
        out += body
    return '\n'.join(out)


def check(root):
    """Raise AssertionError when the manifest no longer describes the tree under root."""
    root = pathlib.Path(root)
    files = json.loads((root / MANIFEST).read_text())['files']
    assert files, 'the manifest lists no files'
    for name, entry in files.items():
        target = root / SOURCES / entry['path']
        assert target.is_file(), '%s: %s is not in this tree' % (name, entry['path'])
        text = target.read_text()
        lines = text.split('\n')
        assert hashlib.sha256(text.encode()).hexdigest() == entry['sha256'], 'recorded sha256 is not the file sha ' + name
        assert rebuild(entry, lines) == text, 'rebuilding from the ranges does not reproduce ' + name
        # 3: the ranges tile the file
        covered = len(entry['preamble'])
        previous_end = 0
        names = set()
        for part in entry['parts']:
            assert part['file'] not in names, 'part listed twice ' + part['file']
            names.add(part['file'])
            assert part['start'] >= previous_end, 'ranges overlap at ' + part['file']
            previous_end = part['start'] + part['body_lines']
            covered += part['body_lines']
        assert covered == len(lines), ('the ranges cover %d of %d lines in %s: a line belongs to no part'
                                      % (covered, len(lines), name))
        for part in entry['parts']:
            assert part['body_lines'] > 0, 'empty part ' + part['file']


def clone():
    d = pathlib.Path(tempfile.mkdtemp())
    (d / MANIFEST).parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(R / MANIFEST, d / MANIFEST)
    for entry in json.loads((R / MANIFEST).read_text())['files'].values():
        target = d / SOURCES / entry['path']
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(R / SOURCES / entry['path'], target)
    return d


def mutate(kind):
    d = clone()
    files = json.loads((d / MANIFEST).read_text())['files']
    name, entry = next(iter(files.items()))
    target = d / SOURCES / entry['path']
    man_p = d / MANIFEST
    if kind == 'byte-flip':
        target.write_text(target.read_text().replace('func ', 'fund ', 1))
    elif kind == 'recorded-sha':
        entry['sha256'] = '0' * 64
        man_p.write_text(json.dumps({'files': files}))
    elif kind == 'dropped-part':
        entry['parts'].pop()
        man_p.write_text(json.dumps({'files': files}))
    elif kind == 'inserted-block':
        lines = target.read_text().split('\n')
        lines.insert(len(entry['preamble']) + 1, '// a block the manifest never recorded')
        target.write_text('\n'.join(lines))
    elif kind == 'missing-file':
        target.unlink()
    else:
        raise KeyError(kind)
    return d


MUTANTS = ['byte-flip', 'recorded-sha', 'dropped-part', 'inserted-block', 'missing-file']

if __name__ == '__main__':
    check(R)
    files = json.loads((R / MANIFEST).read_text())['files']
    print('PASS live tree: %d file(s) named, ranges tile, rebuild byte-exact (%s)'
          % (len(files), ', '.join('%s: %d parts' % (n, len(e['parts'])) for n, e in files.items())))
    check(clone())
    print('PASS clean clone')
    bad = []
    for kind in MUTANTS:
        try:
            check(mutate(kind))
            bad.append(kind)
        except (AssertionError, FileNotFoundError, KeyError):
            pass
    assert not bad, 'mutants not killed: %s' % bad
    print('PASS %d/%d mutants killed' % (len(MUTANTS), len(MUTANTS)))
