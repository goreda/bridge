#!/usr/bin/env python3
"""Guard for the headless export driver (199ep). Source pins on the Swift entry (Swift is NOT compiled here), the AppDelegate hook, and the script run end to end against a stand-in app (ffmpeg + ffprobe + python3
on the worker; the real app run is NOT_RUN). Exit 2 = NOT_RUN (no ffmpeg)."""
import os, re, shutil, stat, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def rd(p): return open(os.path.join(ROOT, p)).read()
drv = rd('Sources/gor/Export/UI.swift').split('// MARK: - ExportHeadlessDriver.swift', 1)[1]; app = rd('Sources/gor/App/AppDelegate.swift')   # the driver is the last section of UI.swift
pins = ['ExportAsSeenAction(controller: nil)', 'ExportAsSeenPreflight.run(adapter: recording', 'ExportStartRecordingAdapter(base: adapter)', 'ExportStartAssembly.makeInputs(result: result, adapter: adapter',
        'ExportStartCoordinator()', 'ExportStartOperation.production(background: background', 'ExportStartEvidenceStash.shared.recordPlaying', 'DispatchQueue.global(qos: .userInitiated).async { exit(run()) }',
        'RESULT published path=', 'RESULT refused', 'RESULT timeout', 'RESULT setup', 'GOR_EXPORT_HEADLESS_DRIVER', 'photon-grain/GR_ANIM_BUCKET', 'scriptHashes: ["photon-grain"', '"anim_offset": "0"',
        'func playingSourceIdentity() -> ExportFileIdentity? { real.fileIdentity(path) }', 'GORResources.vendor()?.appendingPathComponent("mpv/bin/mpv")']
fails = [('pin', p) for p in pins if p not in drv]
if 'if ExportHeadlessDriver.runIfRequested() { return }' not in app: fails.append(('AppDelegate hook',))
if app.index('ExportHeadlessDriver.runIfRequested()') > app.index('StagedRunPaths.prepare()'): fails.append(('hook must come first',))
for banned in ['ExportMpvRenderProducer(', 'ExportMpvProcessSource(', 'ExportLibavBackend', 'ExportRunConstruction.']:
    if banned in drv: fails.append(('driver re-implements the pipeline: ' + banned,))
if re.search(r'[\u2014]', drv): fails.append(('em dash in the driver',))
if shutil.which('ffmpeg') is None or shutil.which('ffprobe') is None:
    print('NOT_RUN: no ffmpeg/ffprobe; source pins', 'FAIL' if fails else 'ok', fails); sys.exit(2 if not fails else 1)
d = tempfile.mkdtemp(); script = os.path.join(ROOT, 'tools/export_headless_driver.sh')
def fake(body):
    p = os.path.join(d, 'fakeapp.sh'); open(p, 'w').write('#!/bin/bash\n' + body); os.chmod(p, 0o755); return p
good = fake('O="${GOR_EXPORT_HEADLESS_DRIVER%.mov}-gor-1.mov"\nffmpeg -v error -y -i "$GOR_EXPORT_HEADLESS_DRIVER" -c:v libx264 -crf 20 "$O" && echo "RESULT published path=$O bytes=1"\n')
r = subprocess.run([script, good, d + '/w1'], capture_output=True, text=True)
if r.returncode != 0 or 'REPORT ok' not in r.stdout or 'probed 73' not in r.stdout: fails.append(('script good run', r.returncode, r.stdout[-300:], r.stderr[-200:]))
bad = fake('echo "RESULT refused preflight: test"; exit 3\n')
r = subprocess.run([script, bad, d + '/w2'], capture_output=True, text=True)
if r.returncode != 3 or 'RESULT refused preflight: test' not in r.stdout: fails.append(('script refusal run', r.returncode, r.stdout[-200:]))
short = fake('O="${GOR_EXPORT_HEADLESS_DRIVER%.mov}-gor-1.mov"\nffmpeg -v error -y -i "$GOR_EXPORT_HEADLESS_DRIVER" -frames:v 30 -c:v libx264 "$O" && echo "RESULT published path=$O bytes=1"\n')
r = subprocess.run([script, short, d + '/w3'], capture_output=True, text=True)
if r.returncode != 5: fails.append(('a 30-frame output must exit 5', r.returncode))
frozen = fake('O="${GOR_EXPORT_HEADLESS_DRIVER%.mov}-gor-1.mov"\nffmpeg -v error -y -i "$GOR_EXPORT_HEADLESS_DRIVER" -vf "select=eq(n\\,0),loop=loop=72:size=1:start=0" -c:v libx264 "$O" && echo "RESULT published path=$O bytes=1"\n')
r = subprocess.run([script, frozen, d + '/w4'], capture_output=True, text=True)
if r.returncode != 5 or 'identical pairs' not in r.stdout: fails.append(('frozen output must exit 5', r.returncode, r.stdout[-200:]))
if fails: print('FAIL', fails); sys.exit(1)
print('PASS source pins + hook order + script: good run (73 frames, ok), refusal (rc 3), 30-frame output (rc 5), frozen output (rc 5). Swift compile and the real app run are NOT_RUN')
