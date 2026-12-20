#!/usr/bin/env python3
"""Source-shape guard for Export/MpvSource.swift (199el item 1). NOT a behaviour test: Swift is not compiled on this box (NOT_RUN). Pins what the
render statement may rest on: SDR-only plannedStatement, the run-time readback verify before the statement is set, display state never baked (fixed options),
exact 8->16 widening, strict pts, count equality at EOF. Mutants must go RED."""
import pathlib, sys
R = pathlib.Path(__file__).resolve().parents[2]
S = (R / 'Sources/gor/Export/MpvSource.swift').read_text()
NEED = [
 'guard sourceVerdict == .sdr, (try? look.validate()) != nil else { return nil }',
 'renderPath: .displayReferredSDR, transferIntent: .sdr, framesBakedAsSeen: true,',
 'colorPreservationValidated: false, pixelsModifiedByLook: true, gamutRemappedByLook: false)',
 '("aid", "no"), ("sid", "no"), ("osd-level", "0"), ("keep-open", "always"), ("pause", "yes"), ("target-prim", "bt.709")',
 'guard comparable(name, got) == comparable(name, wanted) else { throw ExportMpvRenderError.lookNotApplied(property: name, wanted: wanted, got: got) }',
 'try ExportMpvLook.verify(look: look, readback: { try source.readback(property: $0) })\n        lock.lock(); statement = planned; lock.unlock()',
 'd[o] = v; d[o + 1] = v; o += 2',
 'guard raw.pts >= 0 else { throw ExportFrameError.pts("negative pts \\(raw.pts)") }',
 'guard raw.pts > l else { throw ExportFrameError.pts("pts \\(raw.pts) after \\(l)") }',
 'guard delivered == expectedFrameCount else { throw ExportMpvRenderError.countMismatch(delivered: delivered, expected: expectedFrameCount) }',
 'guard !claimed else', 'colorTuple: .sdr709, ordinal: delivered',
 'guard raw.width == job.raster.w, raw.height == job.raster.h else',
 'log("render start: frames=', 'log("render ready: instance open and look verified', 'log("render first frame after', 'log("render interrupt: stop requested', 'log("render release: closing', 'let ended = isInterrupted ? "stopped" : (delivered == expectedFrameCount ? "done" : "failed")', 'source.cancel()\n    }',
]
def check(t): return [n for n in NEED if n not in t]
errs = check(S)
if 'statement = planned' in S and S.index('try ExportMpvLook.verify(look: look') > S.index('statement = planned'): errs.append('order')
muts = {'hdr allowed': ('guard sourceVerdict == .sdr, ', 'guard '), 'preservation claimed': ('colorPreservationValidated: false', 'colorPreservationValidated: true'),
 'gamut claimed none removed': ('gamutRemappedByLook: false)', 'gamutRemappedByLook: true)'), 'osd baked': ('("osd-level", "0")', '("osd-level", "1")'),
 'verify skipped': ('try ExportMpvLook.verify(look: look, readback: { try source.readback(property: $0) })\n        lock.lock(); statement = planned; lock.unlock()', 'lock.lock(); statement = planned; lock.unlock()'),
 'verify loosened': ('guard comparable(name, got) == comparable(name, wanted) else', 'guard got.count >= 0 else'), 'widen wrong': ('d[o] = v; d[o + 1] = v;', 'd[o] = v; d[o + 1] = 0;'),
 'pts any order': ('guard raw.pts > l else', 'guard raw.pts >= l else'), 'count unchecked': ('guard delivered == expectedFrameCount else', 'guard delivered >= 0 else'),
 'no end row': ('let ended = isInterrupted ?', 'let ended = false ?'), 'stop not cancelling': ('source.cancel()\n    }', '}'), 'no ready row': ('log("render ready:', 'log("x:'),
 'raster unchecked': ('guard raw.width == job.raster.w, raw.height == job.raster.h else', 'guard true else')}
for n, (a, b) in muts.items():
    assert a in S, 'anchor ' + n
    if not check(S.replace(a, b, 1)) and not ('order' in errs): errs.append('mutant not caught: ' + n)
if errs: print('FAIL', errs); sys.exit(1)
print('ok: producer pinned, %d mutants caught' % len(muts))
