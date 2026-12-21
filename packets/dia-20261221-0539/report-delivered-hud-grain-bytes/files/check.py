#!/usr/bin/env python3
"""report-delivered-hud-grain-bytes: what the delivered bytes carry, and what the lab cannot run."""
import hashlib, pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
lua = (root / 'photon-hud.lua').read_text(encoding='utf-8')
py = (root / 'measure_write_step.py').read_text(encoding='utf-8')
T = lua.split('\n'); P = py.split('\n')
def line(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('the-fold-state-table', line(143) == 'local hud_fold_state = {', 'line 143: %r' % line(143))
check('the-open-resets-every-section', line(883) == 'for _, state in pairs(hud_fold_state) do' and 'state.revealed' in line(886), 'lines 883/886: %r %r' % (line(883), line(886)))
check('the-open-draws-immediately', line(893) == 'draw_hud()', 'line 893: %r' % line(893))
check('the-launch-handler-asks-grain-for-its-state', line(313) == 'mp.register_event("file-loaded", function()' and 'photon-grain-hud-state-request' in line(325), 'lines 313/325: %r %r' % (line(313), line(325)))
check('the-owner-field-report-is-named', 'owner' in line(879) and '2026-12-10' in line(880), 'lines 879-880: %r %r' % (line(879), line(880)))
check('this-is-the-delivered-hud-file', hashlib.sha256(lua.encode()).hexdigest() == '2752d3b0d4df51c0a8d916631f85fd4f176574f7365c49a24c1bd1731b0e6418', 'sha256: %s' % hashlib.sha256(lua.encode()).hexdigest())
check('the-criterion-is-in-the-packet', len(P) >= 247 and hashlib.sha256(py.encode()).hexdigest() == '2d5f2758dd98f77f7fb45a70bf8a0b6f9828b6299b4cc8b4ced8db7e76d673b6', 'lines: %d' % len(P))
check('the-criterion-needs-lupa', 'from lupa import LuaRuntime' in P[41], 'line 42: %r' % P[41].strip())
sys.exit(1 if fails else 0)
