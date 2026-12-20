#!/usr/bin/env python3
"""Live-host metadata proof (planned tooling proof; no runtime source is changed, no historical pin is overwritten).
Flip-era anchors (re-anchored at the gate12/live-host-proof row, after the a5603ded3e flip): the live map host pin is
the canonicalized live host, so the proof is live == map header + imports + exact current sections (Display), and for
Platform QuitChildKiller: live == header + the 7-line conditional import block ABOVE the banner, block bytes pinned,
banner anchor unique, and the inverse reorder (strip header, reinsert block after the anchor) pinned to the recorded
rebuilt_sha256. The pre-flip historical inverse anchors are DEAD and dropped: the display historical host bc6c5dac is
not reproducible after the 199u section re-epoch, and the quit historical ffbea2ba is not reproducible after the
station-move BEGIN/END markers left the live host (both stay recorded: superseded_source in the 199u maps, lineage in
live-host-proof.json). Python byte reconstruction only: NOT native/Swift/source-compile equivalence (swiftc not run).
The historical display/platform tests stay as they are (RED here)."""
import hashlib, importlib.util, json, pathlib, sys
R = pathlib.Path(__file__).resolve().parents[2]
SHA = lambda s: hashlib.sha256(s.encode()).hexdigest()
def load(n, p):
    s = importlib.util.spec_from_file_location(n, p); m = importlib.util.module_from_spec(s); s.loader.exec_module(m); return m
pp = load('live_pp_split', R / 'Tests/Structure/pp_split.py')
rec = json.loads((R / 'Tests/Structure/live-host-proof.json').read_text())

def display(text, root, r):
    """Return None when proven, else a reason."""
    dm = json.loads((root / 'Tests/Structure/199u-display-map.json').read_text())
    host, h = next(iter(dm['hosts'].items())); assert host == r['host']
    ss = pp.source_sections(root)
    tail = ''.join(x + '\n' for x in h['imports']) + '\n' + ''.join('// MARK: - ' + n + '\n' + ss.section_text_exact(root, n) for n in h['units'])
    live_expected = ''.join(x + '\n' for x in h['header']) + tail
    if SHA(live_expected) != h['sha256']: return 'map host pin != header+imports+sections reconstruction'
    if SHA(text) != r['live_sha256'] or len(text.splitlines()) != r['live_lines']: return 'live raw pin'
    if SHA(text) != h['sha256']: return 'live != map host pin'
    st = pp.strip_station_header(text, pathlib.Path(host).name, root / host)
    if st == text: return 'no canonical header'
    return None if st == tail else 'stripped live != expected tail'

def quit_child(text, root, r):
    st = pp.strip_station_header(text, 'QuitChildKiller.swift', root / r['host'])
    if st == text: return 'no canonical header'
    if SHA(text) != r['live_sha256'] or len(text.splitlines()) != r['live_lines']: return 'live raw pin'
    L = st.split('\n'); n = r['block_lines']; block = '\n'.join(L[:n]) + '\n'; rest = '\n'.join(L[n:])
    if SHA(block) != r['block_sha256']: return 'conditional import block bytes'
    if rest.count(r['anchor']) != 1: return 'anchor not unique'
    cut = rest.index(r['anchor']) + len(r['anchor'])
    rebuilt = rest[:cut] + block + rest[cut:]
    return None if SHA(rebuilt) == r['rebuilt_sha256'] else 'inverse reorder != recorded rebuilt pin'

D = (R / rec['display']['host']).read_text(); Q = (R / rec['quit']['host']).read_text()
assert display(D, R, rec['display']) is None, display(D, R, rec['display'])
assert quit_child(Q, R, rec['quit']) is None, quit_child(Q, R, rec['quit'])
bad = []
def rej(name, res):
    if res is None: bad.append(name)
rd, rq = rec['display'], rec['quit']
rej('display:body-line-edit', display(D.replace('final class BrightnessController', 'final class BrightnessControllerX', 1), R, dict(rd, live_sha256=SHA(D.replace('final class BrightnessController', 'final class BrightnessControllerX', 1)))))
rej('display:uses-line-broken', display(D.replace('// Uses:', '// Use:', 1), R, dict(rd, live_sha256=SHA(D.replace('// Uses:', '// Use:', 1)))))
rej('display:import-deleted', display(D.replace('import AppKit\n', '', 1), R, dict(rd, live_sha256=SHA(D.replace('import AppKit\n', '', 1)))))
rej('display:extra-comment', display(D.replace('import AppKit\n', '// stray\nimport AppKit\n', 1), R, dict(rd, live_sha256=SHA(D.replace('import AppKit\n', '// stray\nimport AppKit\n', 1)))))
rej('display:raw-pin-stale', display(D, R, dict(rd, live_sha256='0' * 64)))
def q(name, t):
    rej('quit:' + name, quit_child(t, R, dict(rq, live_sha256=SHA(t), live_lines=len(t.splitlines()))))
q('conditional-endif-missing', Q.replace('#endif\n', '', 1))
q('conditional-else-changed', Q.replace('#else\n', '#elseif\n', 1))
q('import-duplicated', Q.replace('import Glibc\n', 'import Glibc\nimport Glibc\n', 1))
q('import-missing', Q.replace('import Darwin\n', '', 1))
q('banner-line-changed', Q.replace('Every attempt logs pid, signal name, rc and errno.', 'Every attempt logs pid.', 1))
q('anchor-duplicated', Q + rq['anchor'])
q('body-line-changed', Q.replace('final class QuitChildKiller {', 'final class QuitChildKiller2 {', 1))
q('block-reinserted-in-body', Q + '\n' + '\n'.join(Q.split('\n')[4:11]) + '\n')
q('header-broken', Q.replace('// Engine: none', '// Engine: x', 1))
if bad: print('FAIL mutants not rejected:', bad); sys.exit(1)
print('PASS live hosts: Display (live == map header+imports+exact sections) and QuitChildKiller (header + conditional import block pinned above banner; inverse reorder == recorded rebuilt pin) exact; 14 mutants REJECT. Historical inverse anchors dropped at the flip (see docstring). Python bytes only; Swift/native NOT_RUN')
