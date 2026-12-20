#!/usr/bin/env python3
"""Production pp_split.part_text integration: only the canonical 4-line station header is dropped.
ACCEPT: untouched tree (canonical header) rebuilds the pinned bytes. REJECT (assertion or different bytes, never silent equality):
extra arbitrary leading comment, non-canonical header form, wrong topic, body line deleted, unknown comment between header and imports."""
import hashlib, importlib.util, json, pathlib, shutil, sys, tempfile
R = pathlib.Path(__file__).resolve().parents[2]
PARTS = ('CaptureConsumerRules.swift', 'MusicModeController.swift')
def load(root):
    spec = importlib.util.spec_from_file_location('pp_split', root / 'Tests/Structure/pp_split.py'); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m); return m
def result(root, name):
    try: return hashlib.sha256(load(root).part_text(root, name).encode()).hexdigest()
    except AssertionError: return 'ASSERT'
def clone():
    d = pathlib.Path(tempfile.mkdtemp())
    shutil.copytree(R / 'Tests/Structure', d / 'Tests/Structure', ignore=shutil.ignore_patterns('__pycache__'))
    shutil.copytree(R / 'Sources', d / 'Sources')
    return d
def edit(d, name, f):
    m = load(d); host = m.part_host(d, name); before = m.source_sections(d).section_text_exact(d, name); after = f(before)
    assert before != after and host.read_text().count(before) == 1, ('mutation not applied', name)
    host.write_text(host.read_text().replace(before, after, 1))
base = {n: result(R, n) for n in PARTS}
man = {p['file']: p['current_sha256'] for f in json.loads((R / 'Tests/Structure/pp-split-manifest.json').read_text())['files'].values() for p in f['parts'] if 'current_sha256' in p}
bad = []
for n in PARTS:
    if base[n] != man[n]: bad.append(('canonical not accepted', n))
MUT = {
 'extra-leading-comment': lambda t: t.split('\n', 4)[0] + '\n' + t.split('\n', 4)[1] + '\n' + t.split('\n', 4)[2] + '\n' + t.split('\n', 4)[3] + '\n// stray note\n' + t.split('\n', 4)[4],
 'extra-comment-before-header': lambda t: '// stray note\n' + t,
 'header-missing-uses': lambda t: '\n'.join(t.split('\n')[:2] + t.split('\n')[3:]),
 # The part body can now lead with a doc comment (CaptureConsumerRules in ThreeD/VR.swift:2665); the wrong-topic
 # mutant flips the leading line in either form and must still be rejected, never silently equal.
 'wrong-topic': lambda t: ('// Wrong/' + t.split('/', 2)[2]) if t.startswith('// ') else ('/// Wrong part topic' + t[t.index('\n'):] if t.startswith('///') else t),
 'body-line-deleted': lambda t: t.rstrip('\n').rsplit('\n', 2)[0] + '\n' + t.rstrip('\n').rsplit('\n', 1)[1] + '\n',
}
for n in PARTS:
    for k, f in MUT.items():
        d = clone()
        try:
            edit(d, n, f); got = result(d, n)
            if got == base[n]: bad.append(('silently equal', n, k))
        except AssertionError as e:
            if 'mutation not applied' in str(e): bad.append(('mutant inapplicable', n, k))
        finally: shutil.rmtree(d, ignore_errors=True)
if bad: print('FAIL', bad); sys.exit(1)
print('PASS part_text strict header: canonical accepted (%d parts), %d mutants x %d parts never silently equal' % (len(PARTS), len(MUT), len(PARTS)))
