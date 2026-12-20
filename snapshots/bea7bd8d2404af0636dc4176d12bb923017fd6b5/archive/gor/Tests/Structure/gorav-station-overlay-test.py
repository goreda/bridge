#!/usr/bin/env python3
"""arch-198y: old checkout plus new overlay must not compile duplicate sources."""
from pathlib import Path
import hashlib
import importlib.util
import json
import shutil
import tempfile

ROOT = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location('retire', Path(__file__).with_name('retire-overlay.py'))
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)
manifest = json.loads(Path(__file__).with_name('retirements.json').read_text())
old = json.loads(Path(__file__).with_name('overlay-old-sources.json').read_text())
# Measured at published 3e1361f2, 8975a00c and HEAD: the old selector (destination startswith Sources/gor/Gor AND
# replacement digest == retired sha) selects 0 rows, because the Gor* stations moved under Sources/gor/Engine/ and their
# retired bodies differ from the replacements. The old shape (>= 18) is therefore not restorable; it is replaced by an
# exact closed identity set of retired source -> current destination (no threshold, no pattern).
EXPECTED = {
    'Sources/gor/GorAVAppGate.swift': 'Sources/gor/Engine/GorAVAppGate.swift',
    'Sources/gor/GorAVHostMotion.swift': 'Sources/gor/Engine/GorAVHostMotion.swift',
    'Sources/gor/GorAVHostWindow.swift': 'Sources/gor/Engine/GorAVHostWindow.swift',
    'Sources/gor/GorAVLocalOffer.swift': 'Sources/gor/Engine/GorAVLocalOffer.swift',
    'Sources/gor/GorAVNativeGate.swift': 'Sources/gor/Engine/GorAVNativeGate.swift',
    'Sources/gor/GorAVPlayerHost.swift': 'Sources/gor/Engine/GorAVPlayerHost.swift',
    'Sources/gor/GorAVStreamAdmission.swift': 'Sources/gor/Engine/GorAVStreamAdmission.swift',
}
by_path = {}
for row in manifest['entries']:
    assert row['path'] not in by_path or row['path'] not in EXPECTED, 'duplicate retirement row ' + row['path']
    by_path[row['path']] = row
rows = [by_path[path] for path in EXPECTED]
assert len(rows) == 7 and len({row['path'] for row in rows}) == 7
for row in rows:
    assert list(row['replacements']) == [EXPECTED[row['path']]], ('identity set differs', row['path'], list(row['replacements']))
    assert hashlib.sha256(old[row['path']].encode()).hexdigest() == row['sha256'], ('retired source hash', row['path'])
    assert hashlib.sha256((ROOT / EXPECTED[row['path']]).read_bytes()).hexdigest() == row['replacements'][EXPECTED[row['path']]], ('replacement hash', row['path'])
assert len(set(EXPECTED.values())) == 7, 'duplicate destination'
with tempfile.TemporaryDirectory() as directory:
    base = Path(directory)
    project = base / 'project'
    backups = project / '.gor-backups'
    external = base / 'retired'
    for row in rows:
        before = project / row['path']
        before.parent.mkdir(parents=True, exist_ok=True)
        before.write_text(old[row['path']])
    # Overlay behaves like the installed updater: omitted old paths still exist.
    for row in rows:
        for destination in row['replacements']:
            target = project / destination
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(ROOT / destination, target)
    sources = project / 'Sources/gor'
    assert len(list(sources.rglob('*.swift'))) == 2 * len(rows)
    inventory = project / 'Tests/Structure/retirements.json'
    inventory.parent.mkdir(parents=True)
    inventory.write_text(json.dumps({'schema': 1, 'entries': rows}))
    prior = backups / '261118-021100-pre-update'
    prior.mkdir(parents=True)
    (prior / 'changes.txt').write_text('')
    result = MODULE.retire(project, backups, external)
    assert len(list(sources.rglob('*.swift'))) == len(rows)
    for row in rows:
        assert not (project / row['path']).exists()
        for destination, digest in row['replacements'].items():
            assert hashlib.sha256((project / destination).read_bytes()).hexdigest() == digest
        assert (result / 'retired-inputs' / row['path']).read_text() == old[row['path']]
    assert MODULE.retire(project, backups, external) is None
    # Actual rollback manifest restores every original byte.
    for line in (result / 'changes.txt').read_text().splitlines():
        kind, path = line.split('\t')
        assert kind == 'deleted'
        shutil.copy2(result / path, project / path)
    assert all((project / row['path']).read_text() == old[row['path']] for row in rows)
print('PASS station dirty overlay: %d source copies -> %d unique destinations; exact originals backed up; idempotence and rollback PASS' % (2 * len(rows), len(rows)))
