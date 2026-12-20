#!/usr/bin/env python3
"""Crop detect -> apply -> no reset -> window fit guard (owner P0, 2026-11-28 12:36 log: Himiko.1974 run).
Root cause pinned: mpv's first fullscreen report (nil -> false) raised user-data/gor/window-transition and nothing
cleared it outside fullscreen, so gor-fit.lua dropped every crop-packet (reason=window-transition): source crop never
applied, receipt unresolved, window never fit. Usage: crop-window-fit-guard-test.py [ROOT] (ROOT = archive/gor tree).
Runs on Linux: a model of the flag lifecycle driven by the extracted Swift condition, plus source pins. Swift derlenmedi.
Mutants must go RED."""
import pathlib, re, sys
R = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path(__file__).resolve().parents[2]
A = (R / 'Sources/gor/App/AppDelegate.swift').read_text()
L = (R / 'Resources/vendor/mpv/scripts/gor-fit.lua').read_text()

def check(a, lua):
    errs = []
    m = re.search(r'func noteMPVFullscreen\(.*?\n    }\n', a, re.S)
    if not m: return ['noteMPVFullscreen missing']
    body = m.group(0)
    lv = re.search(r'let leavingFullscreen = ([^\n]+)', body)
    if not lv: errs.append('no leavingFullscreen decision'); lv_expr = 'True'
    else: lv_expr = lv.group(1).strip()
    if 0 <= body.find('let leavingFullscreen') > body.find('mpvObservedFullscreen = fullscreen'): errs.append('leavingFullscreen read after the observed state is overwritten')
    if 'if leavingFullscreen {\n                    prepareMPVFullscreenTransition()' not in body: errs.append('false branch does not gate the transition on leavingFullscreen')
    # model: flag lifecycle for a sequence of mpv fullscreen reports, the Swift expression evaluated on the model state
    def run(reports):
        obs, was, flag = None, False, False
        for r in reports:
            if obs != r:
                leaving = eval(lv_expr.replace('||',' or ').replace('mpvObservedFullscreen == true', 'obs is True').replace('mpvWasFullscreen', 'was').replace('true','True'))
                obs = r
                if r:
                    flag = True; was = True            # beginMPVFullscreenEntry -> prepare (true)
                else:
                    if leaving: flag = True            # prepare (true)
                    if was: was = False; flag = False  # only a real fullscreen exit has a restore path that clears it
        return flag
    if run([False]): errs.append('startup report raises window-transition: crop-packet would be dropped for the whole load')
    if run([False, False]): errs.append('repeat false report raises window-transition')
    if run([False, True]) is not True: errs.append('entering fullscreen no longer raises window-transition')
    if run([False, True, False]): errs.append('flag left raised after fullscreen exit settles')
    # contract with the Lua side: transition still fences crop packets (fullscreen safety), nothing else raises it
    if 'fence stuck without fullscreen; cleared' not in lua or 'now-transition_fence_since>4' not in lua or 'mp.set_property_native("user-data/gor/window-transition",false)' not in lua: errs.append('gor-fit stuck window-transition self-heal missing')
    if 'drop("window-transition"' not in lua: errs.append('gor-fit crop-packet window-transition fence changed')
    sets = [i for i in re.finditer(r'window-transition",true', a)]
    if len(sets) != 1 or 'func prepareMPVFullscreenTransition' not in a[:sets[0].start()].rsplit('\n\n', 1)[-1] + a[max(0, sets[0].start()-400):sets[0].start()]: errs.append('window-transition raised outside prepareMPVFullscreenTransition')
    return errs

P = (R / 'Sources/gor/Player/PPController.swift').read_text()
def check2(a, p):
    e = []
    for n in ['let exitEpoch = mpvFullscreenEpoch', 'exitEpoch == self.mpvFullscreenEpoch', 'self.mpvWasFullscreen, self.mpvRestoreFrame == nil else { return }', 'fullscreen exit had no AX receipt; fence cleared after timeout']:
        if n not in a: e.append('exit timeout missing: ' + n[:40])
    for n in ['pendingMotionRefitAspect = aspect ?? appliedSourceCropAspect; noteRefitGate("crop-motion")', 'if let pending=host.pendingMotionRefitAspect {host.pendingMotionRefitAspect=nil;host.refitWindowForCrop(aspect:pending)}', 'cropMotionTargetRect=nil;pendingMotionRefitAspect=nil']:
        if n not in p: e.append('motion refit replay missing: ' + n[:40])
    return e
def check3(a, lua):
    e = []
    for n in ['media-transition fence stuck; cleared', '(loaded and age>20) or age>120', 'mp.set_property_native("user-data/gor/media-transition",false)', 'else media_fence_since=nil end', 'local media_fence_since=nil']:
        if n not in lua: e.append('media-transition self-heal missing: ' + n[:40])
    for n in ['private func clearWindowTransitionFence()', 'windowTransitionFenceOwner = controller', '(windowTransitionFenceOwner ?? controller)?.ipcCommand']:
        if n not in a: e.append('fence owner clear missing: ' + n[:40])
    if 'controller?.ipcCommand(#"{"command":["set_property","user-data/gor/window-transition",false]}"#)' in a.replace('(windowTransitionFenceOwner ?? controller)?.ipcCommand(#"{"command":["set_property","user-data/gor/window-transition",false]}"#)', ''): e.append('a window-transition false write still depends on controller')
    return e
errs = check(A, L) + check2(A, P) + check3(A, L)
for x_, y_ in [('(loaded and age>20) or age>120', '(loaded and age>2) or age>120'), ('windowTransitionFenceOwner = controller\n', '')]:
    src = L if 'age' in x_ else A
    if x_ not in src: errs.append('needle gone: ' + x_[:30]); continue
    if not check3(A.replace(x_, y_, 1) if src is A else A, L.replace(x_, y_, 1) if src is L else L): errs.append('mutant not caught: ' + x_[:30])
for x, y in [('let exitEpoch = mpvFullscreenEpoch', 'let exitEpoch = 0'), ('host.pendingMotionRefitAspect=nil;host.refitWindowForCrop', 'host.refitWindowForCrop')]:
    if not (check2(A.replace(x, y, 1), P.replace(x, y, 1))): errs.append('mutant not caught: ' + x[:40])
for x, y in [('let leavingFullscreen = mpvObservedFullscreen == true || mpvWasFullscreen', 'let leavingFullscreen = true'),
             ('if leavingFullscreen {\n                    prepareMPVFullscreenTransition()', 'if true {\n                    prepareMPVFullscreenTransition()')]:
    if x not in A: errs.append('needle gone: ' + x[:40]); continue
    if not check(A.replace(x, y, 1), L): errs.append('mutant not caught: ' + x[:40])
if errs: print('FAIL', errs); sys.exit(1)
print('ok: crop window-transition lifecycle pinned (startup false report does not fence crop packets), mutants caught (Swift derlenmedi)')
