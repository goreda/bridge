#!/usr/bin/env python3
"""199u model of the ThreeD split pins. The five live station files Sources/gor/ThreeD/{Source,Depth,Prepare,Render,Control}.swift each match their
manifest current_sha256, carry the former file-wide import union in their header, stay inside the 150-4000 line band, and carry no BEGIN/END section
markers. The pinned pre-edit fixtures still rebuild the former single-file Sources/gor/gor/ThreeD.swift byte-exact (original sha256 pin, 68 sections,
declaration set). text(root)/path(root) give the current concatenated view. Each mutant must turn the checks RED."""
import hashlib, importlib.util, json, pathlib, re, shutil, sys, tempfile
R = pathlib.Path(__file__).resolve().parents[2]
ORIGINAL_SHA = '2b06e395bbe7dfbfaeb2a242336097f1b1db48e8d09da867f8ed6ce03e08a51e'
STATIONS = ['Source', 'Depth', 'Prepare', 'Render', 'Control']
CAP, FLOOR = 4000, 150
IMPORT = re.compile(r'^\s*import (\w+)\s*$')
LIVE = 'Sources/gor/ThreeD/'

def load(root):
    spec = importlib.util.spec_from_file_location('threed_split', root / 'Tests/Structure/threed_split.py')
    m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m); return m

def check(root):
    """Raise AssertionError when the tree under root breaks the 199u ThreeD station pins."""
    m = load(root)
    man = json.loads((root / 'Tests/Structure/threed-split-manifest.json').read_text())
    assert sorted(man['stations']) == sorted(STATIONS), 'station set'
    assert man['original']['sha256'] == ORIGINAL_SHA, 'manifest original sha'
    assert not (root / 'Sources/gor/gor/ThreeD.swift').exists(), 'former ThreeD.swift still present'
    for s in STATIONS:
        st = man['stations'][s]
        assert st['file'] == LIVE + s + '.swift', 'station path ' + s
        f = root / st['file']; assert f.is_file() and not f.is_symlink(), st['file']
        raw = f.read_bytes(); txt = raw.decode(); lines = txt.split('\n')
        assert lines[-1] == '', 'trailing newline ' + s
        assert FLOOR <= len(lines) - 1 <= CAP, 'station outside the line band ' + s
        assert hashlib.sha256(raw).hexdigest() == st['current_sha256'], 'live station not pinned ' + s
        assert not any(l.startswith('// BEGIN ') or l.startswith('// END ') for l in lines), 'section marker back in ' + s
        assert all('sha256_current' not in x and 'current_lines' not in x for x in st['sections']), 'stale per-section current pin ' + s
        assert 'current_header_lines' not in st, 'stale current header pin ' + s
        mods = {IMPORT.match(l).group(1) for l in lines[:60] if IMPORT.match(l)}
        assert set(man['original']['import_modules']) <= mods, 'import union lost in ' + s + ' ' + str(sorted(set(man['original']['import_modules']) - mods))
        fx = root / st['historical_fixture']; assert fx.is_file(), 'historical fixture missing ' + s
    assert 'current' not in man, 'whole-text current pin must not exist in the 199u model'
    hdir = root / 'Tests/Structure/threed-split-historical'
    assert sorted(p.name for p in hdir.glob('*')) == sorted(pathlib.Path(st['historical_fixture']).name for st in man['stations'].values()), 'stray or missing historical fixture'
    ht = m.historical_text(root)
    assert hashlib.sha256(ht.encode()).hexdigest() == ORIGINAL_SHA, 'rebuilt historical ThreeD.swift differs'
    names = [s['name'] for st in man['stations'].values() for s in st['sections']]
    assert len(names) == len(set(names)) == len(man['order']) == 68 and sorted(names) == sorted(man['order']), 'sections vs order'
    hd = m.declarations(ht)
    assert len(hd) == man['original']['declaration_count'], 'declaration count'
    assert hashlib.sha256(json.dumps(hd).encode()).hexdigest() == man['original']['declaration_sha256'], 'declaration set differs'
    t = m.text(root)
    assert t == ''.join((root / man['stations'][s]['file']).read_text() for s in man['stations']), 'current view is not the station concatenation'
    p = m.path(root); assert p.read_text() == t, 'path() cache differs from text()'

def clone():
    d = pathlib.Path(tempfile.mkdtemp())
    for rel in ('Tests/Structure/threed_split.py', 'Tests/Structure/threed-split-manifest.json'):
        (d / rel).parent.mkdir(parents=True, exist_ok=True); shutil.copy2(R / rel, d / rel)
    shutil.copytree(R / LIVE, d / LIVE.rstrip('/'))
    shutil.copytree(R / 'Tests/Structure/threed-split-historical', d / 'Tests/Structure/threed-split-historical')
    return d

def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()

def mutate(kind):
    d = clone(); mp = d / 'Tests/Structure/threed-split-manifest.json'; man = json.loads(mp.read_text())
    ctl = d / (LIVE + 'Control.swift'); st = man['stations']['Control']
    def repin():  # keep the pin honest so only the intended defect fires
        st['current_sha256'] = sha(ctl); mp.write_text(json.dumps(man))
    if kind == 'live-edit-unpinned': ctl.write_text(ctl.read_text().replace('struct FilmID', 'struct FilmId', 1))
    elif kind == 'drop-import': txt = ctl.read_text(); assert 'import Metal\n' in txt; ctl.write_text(txt.replace('import Metal\n', '// import Metal\n', 1)); repin()
    elif kind == 'marker-back': ctl.write_text(ctl.read_text() + '// BEGIN relocated X.swift\n'); repin()
    elif kind == 'over-cap': ctl.write_text(ctl.read_text() + '\n' * CAP); repin()
    elif kind == 'under-floor': ctl.write_text('import Foundation\n'); repin()
    elif kind == 'station-pin-stale': st['current_sha256'] = '0' * 64; mp.write_text(json.dumps(man))
    elif kind == 'former-file-back': (d / 'Sources/gor/gor').mkdir(parents=True); (d / 'Sources/gor/gor/ThreeD.swift').write_text('// stale\n')
    elif kind == 'fixture-tamper': fx = d / st['historical_fixture']; b = fx.read_bytes(); fx.write_bytes(b.replace(b'func ', b'fund ', 1))
    elif kind == 'fixture-removed': (d / st['historical_fixture']).unlink()
    elif kind == 'current-text-pin-back': man['current'] = {'sha256': '0' * 64}; mp.write_text(json.dumps(man))
    elif kind == 'manifest-original-sha': man['original']['sha256'] = '1' * 64; mp.write_text(json.dumps(man))
    elif kind == 'station-missing': ctl.unlink()
    else: raise KeyError(kind)
    return d
MUTANTS = ['live-edit-unpinned', 'drop-import', 'marker-back', 'over-cap', 'under-floor', 'station-pin-stale', 'former-file-back',
           'fixture-tamper', 'fixture-removed', 'current-text-pin-back', 'manifest-original-sha', 'station-missing']

HIDDEN = 'i.isHidden = ThreeDRunnerRegistry.runner == nil   // B4: unbuilt tiers are hidden, re-checked every menu open'

def menu_slice(text):
    """tools/architecture.py menu-preservation slice: the ThreeDMenu class body found in marker-free 199u text."""
    spec = importlib.util.spec_from_file_location('architecture', R / 'tools/architecture.py')
    a = importlib.util.module_from_spec(spec); spec.loader.exec_module(a); return a._menu_class_text(text)

def check_menu(text):
    """The menu-preservation contract holds on marker-free text: the class is found, nothing is hidden by `advanced: true`, and the only isHidden line is the B4 one."""
    menu = menu_slice(text); assert menu is not None, 'ThreeDMenu class not found'
    assert 'func validateMenuItem' in menu, 'menu slice lost validateMenuItem'
    assert 'advanced: true' not in menu, 'advanced: true in menu'
    assert [l.strip() for l in menu.splitlines() if 'isHidden' in l] == [HIDDEN], 'isHidden lines'

def menu_mutants(text):
    assert '// BEGIN ' not in text and '// END ' not in text, 'live text must be marker-free'
    out = {'class-renamed': text.replace('final class ThreeDMenu:', 'final class ThreeDMenuX:', 1),
           'advanced-added': text.replace('final class ThreeDMenu: NSObject, NSMenuItemValidation, NSMenuDelegate {\n', 'final class ThreeDMenu: NSObject, NSMenuItemValidation, NSMenuDelegate {\n    let probe = Row(advanced: true)\n', 1),
           'second-hidden': text.replace('final class ThreeDMenu: NSObject, NSMenuItemValidation, NSMenuDelegate {\n', 'final class ThreeDMenu: NSObject, NSMenuItemValidation, NSMenuDelegate {\n    var z = 0; func q(_ i: NSMenuItem) { i.isHidden = true }\n', 1),
           'unbalanced': text.replace('final class ThreeDMenu: NSObject, NSMenuItemValidation, NSMenuDelegate {\n', 'final class ThreeDMenu: NSObject, NSMenuItemValidation, NSMenuDelegate {{\n', 1)}
    for k, v in out.items(): assert v != text, 'menu mutant did not change the text ' + k
    return out

if __name__ == '__main__':
    check(R); print('PASS live tree: five ThreeD stations pinned, no markers, historical rebuild %s, 68 sections, declarations' % ORIGINAL_SHA[:8])
    check(clone()); print('PASS clean clone')
    live = load(R).text(R); check_menu(live); print('PASS menu contract on marker-free live text (ThreeDMenu class slice, no advanced: true, one isHidden line)')
    for k, v in menu_mutants(live).items():
        try: check_menu(v); raise SystemExit('menu mutant not killed: ' + k)
        except AssertionError: pass
    print('PASS 4/4 menu mutants killed')
    bad = []
    for k in MUTANTS:
        try: check(mutate(k)); bad.append(k)
        except (AssertionError, FileNotFoundError, KeyError): pass
    assert not bad, 'mutants not killed: ' + str(bad)
    print('PASS %d/%d mutants killed' % (len(MUTANTS), len(MUTANTS)))
