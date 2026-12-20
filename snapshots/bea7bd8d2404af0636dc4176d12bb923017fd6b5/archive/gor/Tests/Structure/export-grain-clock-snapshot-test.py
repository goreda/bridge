#!/usr/bin/env python3
"""199eo follow-up: photon-grain publishes its live anim clock (rate, offset) in user-data and photon.lua pins it into scripts["photon-grain"] as anim_rate / anim_offset, refusing the snapshot
without it. Source-level pins with mutants. The vendored Lua is not in every checkout: absent = NOT_RUN (exit 2), never PASS. Lua behaviour is NOT run."""
import pathlib, sys
R = pathlib.Path(__file__).resolve().parents[2]; D = R / 'Resources/vendor/mpv/scripts'
if not (D / 'photon.lua').exists() or not (D / 'photon-grain.lua').exists(): print('NOT_RUN: vendored photon.lua / photon-grain.lua not in this tree'); sys.exit(2)
G = (D / 'photon-grain.lua').read_text(); P = (D / 'photon.lua').read_text()
NG = ['user-data/photon-grain/anim-clock', '{ rate = gr_anim_rate(), offset = gr_anim_offset }', 'local function gr_publish_hud_state()\n    gr_publish_anim_clock()', 'gr_fps = next_fps\n        gr_publish_anim_clock()', 'gr_anim_offset = gr_anim_offset + 137.0\n        gr_publish_anim_clock()', 'gr_anim_offset = 0.0\n    gr_publish_anim_clock()']
NP = ['user-data/photon-grain/anim-clock', 'gcm["anim_rate"] = common.canonical_prop_string(clk.rate)', 'gcm["anim_offset"] = common.canonical_prop_string(clk.offset)', 'grain anim clock (rate, offset) unavailable', 'clk.rate > 0']
errs = [x for x in NG if x not in G] + [x for x in NP if x not in P]
if G.index('local function gr_publish_anim_clock') > G.index('local function gr_publish_hud_state'): errs.append('order')
# the pin must run before the look table (which holds `scripts`) is built, or the clock would not reach the snapshot
PIN, LOOK = 'grain anim clock (rate, offset) unavailable', '        local look = {'
if P.count(LOOK) != 1 or P.index(PIN) > P.index(LOOK): errs.append('anim clock pin must come before the look table is built')
def _bad_order(t): return t.count(LOOK) != 1 or t.index(PIN) > t.index(LOOK)
# order mutant: the pin text moved after the look table must be caught
if not _bad_order(P.replace(PIN, 'X', 1) + '\n' + PIN): errs.append('order mutant not caught')
for t, need, a in [(G, NG, NG[1]), (G, NG, NG[3]), (P, NP, NP[2]), (P, NP, NP[3]), (P, NP, NP[4])]:
    if not [x for x in need if x not in t.replace(a, 'X', 1)]: errs.append('mutant not caught ' + a[:30])
if errs: print('FAIL', errs); sys.exit(1)
print('ok: grain clock published and pinned (Lua not run; 5 mutants caught)')
