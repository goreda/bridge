#!/usr/bin/env python3
"""strip_station_header removes exactly the canonical 4-line station header (tools/check-structure.sh header form) and nothing else.
Every mutant that breaks the form, the stem, the topic, or the surrounding lines must leave the text unchanged or change the body length."""
import importlib.util, pathlib, re, subprocess, sys
R = pathlib.Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('pp_split', R / 'Tests/Structure/pp_split.py'); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
# the regexes must still equal the ones in the structure checker (guards against silent drift)
chk = (R / 'tools/check-structure.sh').read_text()
for rx in (m._H1, m._H2, m._H3, m._H4):
    assert rx.pattern in chk.replace('\\\\', '\\'), ('header regex drifted from check-structure.sh', rx.pattern)
host = R / 'Sources/gor/Camera/BlinkCommandRoute.swift'; name = 'BlinkCommandRoute.swift'
good = ['// Camera/BlinkCommandRoute.swift', '// Blink command mapping.', '// Uses: Foundation', '// Engine: both', 'import Foundation', 'enum BlinkCommandRoute {}', '']
def st(lines, h=host, nm=name):
    t = '\n'.join(lines); return m.strip_station_header(t, nm, h) != t
assert st(good), 'canonical header must be stripped'
assert m.strip_station_header('\n'.join(good), name, host) == '\n'.join(good[4:]), 'exactly 4 lines removed'
def mut(i, v): g = list(good); g[i] = v; return g
cases = {
  'wrong topic': mut(0, '// Cameras/BlinkCommandRoute.swift'), 'wrong stem': mut(0, '// Camera/Other.swift'),
  'camelCase topic digit start': mut(0, '// 1Camera/BlinkCommandRoute.swift'), 'line2 bare': mut(1, '//'),
  'Uses broken': mut(2, '// Usez: Foundation'), 'Uses empty': mut(2, '// Uses: '), 'Engine invalid': mut(3, '// Engine: all'),
  'Engine missing space': mut(3, '// Engine:both'), 'header only 3 lines': good[:3],
}
for k, v in cases.items(): assert not st(v), ('mutant must not strip: ' + k)
assert not st(good, R / 'Sources/gor/Stereo/BlinkCommandRoute.swift'), 'host dir differs from header topic'
# body mutants: a line inserted after the header or removed from it changes the stripped length by exactly that line
base = m.strip_station_header('\n'.join(good), name, host).split('\n')
ins = m.strip_station_header('\n'.join(good[:4] + ['// extra'] + good[4:]), name, host).split('\n')
rem = m.strip_station_header('\n'.join(good[:4] + good[5:]), name, host).split('\n')
assert len(ins) == len(base) + 1 and len(rem) == len(base) - 1, 'body edits must stay visible'
# an extra line INSIDE the header block (5-line header) is not a canonical header
assert m.strip_station_header('\n'.join(good[:4] + ['// more'] + good[4:]), name, host).startswith('// more')
print('PASS station header strip: canonical stripped, %d form mutants unchanged, body edits visible' % len(cases))
