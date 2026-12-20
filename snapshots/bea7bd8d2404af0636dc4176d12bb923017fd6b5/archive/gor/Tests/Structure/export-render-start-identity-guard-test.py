#!/usr/bin/env python3
"""Guard for the first real render-route run (owner's Mac 12:22): Start refused with "the encode backend cannot read the source pts plan" because the look capture carries sourceIdentity nil
(ExportUI PhotonLookCapture construction), so makeInputs' plan-read pin was nil. Pins: makeInputs records the playing open-receipt identity onto the capture it carries, refuses when none exists,
and the plan-read failure names its real cause. NOT a behaviour test (Swift derlenmedi). Mutants must go RED."""
import pathlib, sys
R = pathlib.Path(__file__).resolve().parents[2]
U = (R / 'Sources/gor/Export/UI.swift').read_text()
E = (R / 'Sources/gor/Export/Encoding.swift').read_text()
NEED = ['static func makeInputs(result inResult: ExportPreflightResult', 'var result = inResult',
        'if let mediaPath = result.capture?.mediaPath, result.capture?.sourceIdentity == nil, let playing = adapter.playingSourceIdentity() ?? adapter.fileIdentity(mediaPath) { result.capture?.sourceIdentity = playing }',
        'sourceIdentity: playingSourceIdentity() ?? fileIdentity(path),', 'guard let playing = adapter.playingSourceIdentity() ?? adapter.fileIdentity(job.source.path) else {',
        'guard capture.sourceIdentity != nil else { refused("no source file identity:', 'let why = sourceIdentity == nil ? "the capture carries no source file identity to pin the plan read to"',
        'ExportStartInputs(result: result, adapter: adapter, capture: capture,', 'if let libav = backend as? ExportLibavBackend, let id = sourceIdentity {']
def check(t): return [n for n in NEED if n not in t]
errs = check(U)
if 'let playing = adapter.playingSourceIdentity() ?? adapter.fileIdentity(job.source.path),' not in E: errs.append('construction baseline has no mpv fallback')
body = U.split('static func makeInputs')[1].split('return ExportStartInputs')[0]
if body.index('var result = inResult') > body.index('guard let job = result.job'): errs.append('identity recorded after the guard that reads result.capture')
for a, b in [('result.capture?.sourceIdentity = playing }', '}'), ('sourceIdentity: playingSourceIdentity() ?? fileIdentity(path),', 'sourceIdentity: nil,'), ('guard capture.sourceIdentity != nil else', 'guard true else'), ('var result = inResult', 'let result = inResult'),
             ('ExportStartInputs(result: result,', 'ExportStartInputs(result: inResult,'), ('let why = sourceIdentity == nil ?', 'let why = false ?')]:
    assert a in U, a
    if not check(U.replace(a, b, 1)): errs.append('mutant not caught: ' + a[:40])
if errs: print('FAIL', errs); sys.exit(1)
print('ok: render start identity pinned, 5 mutants caught (Swift derlenmedi)')
