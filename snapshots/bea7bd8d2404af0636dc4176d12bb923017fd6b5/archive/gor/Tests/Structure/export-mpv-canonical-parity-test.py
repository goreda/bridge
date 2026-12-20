#!/usr/bin/env python3
"""Parity of ExportMpvProcessSource.canonicalString (Swift, NOT compiled here) with photon-common.lua canonical_prop_string. No Lua or Swift interpreter exists on this box, so
this is a source-pinned model test: (1) the Lua rules the model relies on are asserted present in the vendored Lua text; (2) the Swift text is asserted to carry the same rules;
(3) a Python model of each is run over shared vectors and must agree. A model is not the real code: Swift stays NOT_RUN. Mutants of the Swift rules must go RED."""
import json, math, pathlib, sys
R = pathlib.Path(__file__).resolve().parents[2]
LUA = next(R.glob('Resources/vendor/mpv/scripts/photon-common.lua'), None)
SW = (R / 'Sources/gor/Export/MpvSource.swift').read_text()
LUA_NEED = ["'[%c\"\\\\]'", "string.format('\\\\u%04x'", 'math.abs(v) < 9007199254740992', 'string.format("%d", v)', 'string.format("%.17g", v)', 'table.sort(keys)', 'if next(v) == nil then return "" end']
SW_NEED = ['u.value < 0x20 || u.value == 0x7f || u == "\\"" || u == "\\\\"', 'String(format: "\\\\u%04x", u.value)', 'abs(d) < 9007199254740992', 'String(Int64(d))', 'String(format: "%.17g", d)',
           'lexicographicallyPrecedes', 'a.isEmpty ? "" : enc(a)', 'm.isEmpty ? "" : enc(m)', 'CFBooleanGetTypeID']
def esc(s): return '"' + ''.join('\\u%04x' % ord(c) if (ord(c) < 0x20 or ord(c) == 0x7f or c in '"\\') else c for c in s) + '"'
def num(d): return str(int(d)) if (d == math.floor(d) and abs(d) < 9007199254740992) else '%.17g' % d
def enc(v):
    if v is None: return 'null'
    if isinstance(v, bool): return 'true' if v else 'false'
    if isinstance(v, (int, float)): return num(v)
    if isinstance(v, str): return esc(v)
    if isinstance(v, list): return '[' + ','.join(enc(x) for x in v) + ']'
    return '{' + ','.join(esc(k) + ':' + enc(v[k]) for k in sorted(v, key=lambda k: k.encode())) + '}'
def canon(v):  # both the Lua function and the Swift one, as written (they share this shape)
    if v is None: return ''
    if isinstance(v, bool): return 'true' if v else 'false'
    if isinstance(v, (int, float)): return num(v)
    if isinstance(v, str): return v
    if isinstance(v, (list, dict)): return '' if not v else enc(v)
VEC = [None, True, False, 0, -3, 7.0, 0.1, 2.5, 1e300, 9007199254740992.0, 'a b', '', [], {}, ['~~/shaders/photon-grain-shader-a.glsl'], ['a', 'b'],
       {'grain': '0.5', 'a"b': 'c\\d', 'Z': '1', 'b': 'x\x01y\x7fz'}, {'k': [1, 2.5, True, None]}, [{'b': 1, 'a': 2}]]
errs = []
if LUA is None: errs.append('vendored Lua not in this tree (Resources/vendor/mpv/scripts/photon-common.lua): rule pins skipped as FAIL')
else:
    lt = LUA.read_text(); errs += ['lua lacks ' + n for n in LUA_NEED if n not in lt]
errs += ['swift lacks ' + n for n in SW_NEED if n not in SW]
for v in VEC:
    a = canon(v)
    if v is not None and not isinstance(v, (bool, int, float, str)) and a:
        if json.loads(a) != json.loads(json.dumps(v)): errs.append('model json differs for %r' % (v,))
for m in [('u.value < 0x20 || u.value == 0x7f', 'u.value < 0x20'), ('abs(d) < 9007199254740992', 'abs(d) < 1e30'), ('m.isEmpty ? "" : enc(m)', 'enc(m)'), ('lexicographicallyPrecedes', '<')]:
    assert m[0] in SW
    if not [n for n in SW_NEED if n not in SW.replace(*m)]: errs.append('mutant not caught: ' + m[1])
if errs: print('FAIL', errs); sys.exit(1)
print('ok: canonicalString pinned to the Lua rules, %d vectors on the model, 4 mutants caught (Swift derlenmedi)' % len(VEC))
