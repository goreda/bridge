#!/usr/bin/env python3
"""Pins for the render-speed gor_diag row (199em item 4 prep): one row at the end of the render phase (completed or stopped) with wall seconds, wall seconds per minute of video, ratio to real
time and fps, from the box's own clock and the plan's own length. Python model of the arithmetic + source pins + mutants. Swift derlenmedi; no run."""
import pathlib, sys
R = pathlib.Path(__file__).resolve().parents[2]
U = (R / 'Sources/gor/Export/UI.swift').read_text(); errs = []
def row(frames, first, last, created, video):
    wall = last - first; per = wall / video * 60 if video and frames > 1 else None
    return dict(open=first - created, wall=wall, perMin=per, ratio=per / 60 if per else None, fps=(frames - 1) / wall if wall > 0 and frames > 1 else None)
r = row(601, 12.0, 72.0, 2.0, 30.0)   # 600 s... model: 601 frames over 60 s wall for 30 s of video
if (r['open'], r['wall'], r['perMin'], r['ratio']) != (10.0, 60.0, 120.0, 2.0) or abs(r['fps'] - 10.0) > 1e-9: errs.append('model %s' % r)
if row(1, 5, 5, 0, 30)['perMin'] is not None or row(5, 1, 3, 0, None)['ratio'] is not None: errs.append('model must not divide by nothing')
NEED = ['func speedRow(ended: String) -> String', 'wallPerVideoMinute=', 'ratioToRealTime=', 'openToFirstFrame=', 'lastFrameUptime = ProcessInfo.processInfo.systemUptime', 'w / v * 60',
        'defer { ExportAsSeenAction.diagRow("render-speed", box.speedRow(ended: ended)) }', 'ended = "stopped(\\(type(of: error)))"', 'progressBox.setVideoSeconds(', 'framesWritten > 1']
def chk(t): return [n for n in NEED if n not in t]
errs += chk(U)
for a, b in [('w / v * 60', 'w / v'), ('defer { ExportAsSeenAction.diagRow("render-speed", box.speedRow(ended: ended)) }', ''), ('progressBox.setVideoSeconds(', 'progressBox.setPlanned('),
             ('lastFrameUptime = ProcessInfo.processInfo.systemUptime', ''), ('ended = "stopped(\\(type(of: error)))"', 'ended = "x"')]:
    if a not in U: errs.append('missing ' + a[:30]); continue
    if not chk(U.replace(a, b, 1)): errs.append('mutant not caught: ' + a[:30])
if errs: print('FAIL', errs); sys.exit(1)
print('ok: render-speed row pinned, 5 mutants caught (Swift derlenmedi)')
