#!/usr/bin/env python3
"""Source-shape guard for the render route wiring (199el item 1 integration). NOT a behaviour test: Swift is not compiled on this box (NOT_RUN). Pins that Start no longer needs a
readback handle, that the render feed is the mpv producer behind the counting wrapper, that the SDR verdict gates it, that the runner is built over the capture-only fence, and that
cancel and teardown reach the feed. Mutants must go RED."""
import pathlib, sys
R = pathlib.Path(__file__).resolve().parents[2]
U = (R / 'Sources/gor/Export/UI.swift').read_text(); C = (R / 'Sources/gor/Export/Receipts.swift').read_text(); A = (R / 'Sources/gor/App/AppDelegate.swift').read_text()
NEED = {
 U: ['guard case .kind(let verdictKind) = ExportColourEvidence.transferVerdict(', 'ExportMpvRenderProducer(source: source, look: capture.look', 'sourceVerdict: verdictKind',
     'return ExportCountingFrameFeed(wrapping: producer, box: progressBox)', 'try ExportMpvLook.ticks(from: plan, timeBase: runTimeBase)', 'guard case .resolved(let p, _) = st else',
     'guard let mpv else { refused(', 'ExportProducerRunContext(capture: capture)', 'makeFeed: nil,'],
 C: ['public static func bindRenderRun(', 'prepared: nil, ownedCommit: nil,', 'cancelRun: { feed.interrupt() }', 'releasePending: { feed.releasePending }', 'feed.release()   // never handed off',
     'if let renderFeed = i.makeRenderFeed {', '{ $0.releasePendingNow() }', 'b?.cancelRun()', 'guard let feed = makeRenderFeed() else'],
 A: ['mpv: self.findMPV().flatMap', 'AppDelegate.writableMPVConfigDir()'],
}
def check(texts):
    return [n for t, ns in NEED.items() for n in ns if n not in texts[t]]
errs = check({U: U, C: C, A: A})
if 'readback handle' in U.split('static func makeInputs')[1].split('return ExportStartInputs')[0]: errs.append('readback handle leg is back in makeInputs')
muts = [(U, 'guard case .kind(let verdictKind) = ExportColourEvidence.transferVerdict(', 'guard case .kind(let verdictKind) = ExportColourEvidence.transferVerdictX('),
        (U, 'sourceVerdict: verdictKind', 'sourceVerdict: .sdr'), (C, 'cancelRun: { feed.interrupt() }', 'cancelRun: { }'), (C, 'releasePending: { feed.releasePending }', 'releasePending: { false }'),
        (C, 'prepared: nil, ownedCommit: nil,', 'prepared: nil, ownedCommit: { b in b(); return nil },'), (C, 'b?.cancelRun()', 'b?.runner.stop(.cancelled)'), (C, 'feed.release()   // never handed off', '// never handed off'),
        (U, 'return ExportCountingFrameFeed(wrapping: producer, box: progressBox)', 'return producer')]
for t, a, b in muts:
    assert a in t, 'anchor ' + a[:40]
    if not check({U: U.replace(a, b) if t is U else U, C: C.replace(a, b) if t is C else C, A: A}): errs.append('mutant not caught: ' + a[:40])
if errs: print('FAIL', errs); sys.exit(1)
print('ok: render route wiring pinned, %d mutants caught' % len(muts))
