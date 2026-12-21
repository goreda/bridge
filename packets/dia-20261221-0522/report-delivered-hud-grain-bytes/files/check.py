#!/usr/bin/env python3
"""report-delivered-hud-grain-bytes: what the desk can read, and what it cannot."""
import hashlib, pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
raw = (root / 'photon-hud.lua').read_text(encoding='utf-8')
T = raw.split('\n')
text = '\n'.join(T)
def line(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('the-fold-state-table-is-built-once', text.count('hud_fold_state = {') == 1, 'assignments: %d' % text.count('hud_fold_state = {'))
check('the-open-handler-resets-only-the-measure-stamp', line(284) == 'mp.register_event("file-loaded", function()' and line(285) == 'HUD_STATE.grain_measure_status = nil' and line(286) == 'HUD_STATE.grain_measure_at = nil', 'lines 284-286: %r %r %r' % (line(284), line(285), line(286)))
check('no-fold-state-reset-at-open', 'hud_fold_state[' not in text.split('local hud_fold_state = {')[0], 'no reset before the table is built')
check('no-grain-state-request-in-this-copy', text.count('photon-grain-hud-state-request') == 0, 'occurrences: %d' % text.count('photon-grain-hud-state-request'))
check('the-f8-toggle-draws-immediately', line(842) == 'draw_hud()', 'line 842: %r' % line(842))
check('draw-hud-is-called-five-times', text.count('draw_hud()') == 5, 'calls: %d' % text.count('draw_hud()'))
check('this-copy-is-not-the-delivered-bytes', hashlib.sha256(raw.encode()).hexdigest() == '43c5ba2af49d23ef4c2f9e110beb3951a561842ba9c54b3793bf44bf07f9b013', 'sha256: %s' % hashlib.sha256(raw.encode()).hexdigest())
sys.exit(1 if fails else 0)
