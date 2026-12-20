#!/usr/bin/env python3
"""Linux guard for Tests/gorTests/ExportRenderRouteBindChecks.swift (the Swift is NOT compiled or run here: NOT_RUN). Pins that the XCTest still asserts what it is for: cancel reaches the feed,
the teardown debt is the feed's releasePending, a refusal releases the feed exactly once, a missing feed is .render, a feed naming another run is .feedRunMismatch. Also pins that the existing
composition checks read BoundRun's optional readback parts through the one `rb` force point. Mutants (assertions deleted or weakened) must go RED."""
import pathlib, sys
R = pathlib.Path(__file__).resolve().parents[2]
T = (R / 'Tests/gorTests/ExportRenderRouteBindChecks.swift').read_text()
C = (R / 'Tests/gorTests/ExportRunCompositionChecks.swift').read_text()
NEED = ['ExportRunComposition.bindRenderRun(', 'XCTAssertEqual(feed.interrupts, 1, "cancelRun is the feed\'s interrupt")', 'XCTAssertTrue(b.releasePendingNow()',
        'XCTAssertFalse(b.releasePendingNow())', 'XCTAssertNil(b.source); XCTAssertNil(b.producer); XCTAssertNil(b.binding', 'XCTAssertEqual(feed.releases, 1, "the never-handed-off feed is released exactly once")',
        'guard case .failure(.render) = none', 'guard case .failure(.runner(.feedRunMismatch)) = res else', 'XCTAssertEqual(nilRun.releases, 1)', 'bind(x, backend: nil, feed: { feed })']
NEED_C = ['func testRenderRouteStartPublishesWithoutTouchingTheWire()', 'XCTAssertEqual(wire.count, 0, "the render route enqueues nothing on the player wire and drops no run")',
          'guard case .finished(.published)? = spy.terminals.first else { return XCTFail("expected published on the render route', 'XCTAssertGreaterThanOrEqual(feed.releases, 1, "the pipeline released the render feed")',
          'func testRenderRouteCancelBeforeRunInterruptsTheFeedAndNeverEntersTheRunner()', 'XCTAssertGreaterThanOrEqual(feed.interrupts, 1, "cancel reached the render feed")',
          'XCTAssertEqual(spy.terminals, [.cancelledBeforeRun]); XCTAssertEqual(ran.count, 0)', 'func testRenderRouteWithoutAFeedIsATypedRefusalAndTheBackendIsClosedOnce()',
          'guard case .refused(.render(_))? = spy.terminals.first', 'enqueueLine: { _, _, _, _, _ in lines.hit(); return false }', 'contract: nil, inner: nil,', 'makeFeed: nil, makeRenderFeed: feed',
          'func interrupt() { interrupts += 1 }']
def check(t, c):
    e = [n for n in NEED if n not in t] + [n for n in NEED_C if n not in c]
    if 'b.source' in c.replace('b.rb.source', '') or 'b.binding' in c.replace('b.rb.binding', '') or 'b.producer' in c.replace('b.rb.producer', ''): e.append('composition checks read an optional part directly')
    if 'var rb: (source: ExportLeasePixelSource, producer: PhotonExportProducer, binding: ExportPreparedRun)' not in c: e.append('rb point missing')
    return e
errs = check(T, C)
muts = [('XCTAssertEqual(feed.interrupts, 1, "cancelRun', 'XCTAssertEqual(feed.interrupts, 0, "cancelRun'), ('XCTAssertTrue(b.releasePendingNow()', 'XCTAssertFalse(b.releasePendingNow()'),
        ('XCTAssertEqual(feed.releases, 1, "the never', 'XCTAssertEqual(feed.releases, 0, "the never'), ('guard case .failure(.render) = none', 'guard case .failure = none'),
        ('XCTAssertEqual(nilRun.releases, 1)', ''), ('XCTAssertNil(b.source); XCTAssertNil(b.producer)', '')]
for a, b in muts:
    assert a in T, a
    if not check(T.replace(a, b, 1), C): errs.append('mutant not caught: ' + a[:40])
for a, b in [('XCTAssertEqual(wire.count, 0, "the render route', 'XCTAssertEqual(wire.count, 1, "the render route'), ('XCTAssertGreaterThanOrEqual(feed.interrupts, 1', 'XCTAssertGreaterThanOrEqual(feed.interrupts, 0'),
             ('contract: nil, inner: nil,', 'contract: try contract(), inner: rig.inner,'), ('guard case .refused(.render(_))? =', 'guard case .refused? =')]:
    assert a in C, a
    if not check(T, C.replace(a, b, 1)): errs.append('mutant not caught: ' + a[:40])
if not check(T, C.replace('b.rb.binding', 'b.binding', 1)): errs.append('mutant not caught: composition reads optional directly')
if errs: print('FAIL', errs); sys.exit(1)
print('ok: render route bind checks pinned, %d mutants caught (Swift derlenmedi)' % (len(muts) + 5))
