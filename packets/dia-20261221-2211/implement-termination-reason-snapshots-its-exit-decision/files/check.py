#!/usr/bin/env python3
"""implement-termination-reason-snapshots-its-exit-decision: the reason and the counts leave in one exit decision."""
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
text = (root / 'DecodedFrameLeaseBridge.swift').read_text(encoding='utf-8')
lines = [l.strip() for l in text.split('\n')]


def body(name):
    src = text.split('\n')
    start = None
    for n, l in enumerate(src):
        if ('func ' + name + '(') in l:
            start = n
            break
    if start is None:
        return ''
    out = []
    for l in src[start + 1:]:
        if l.startswith('    private func ') or l.startswith('    public func ') or l.startswith('    @'):
            break
        out.append(l)
    return '\n'.join(out)


decide = body('decideAndLatchExitLocked')
close = body('close')
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


check('exit-reason-on-the-report',
      'public enum CloseExit' in text and 'public var exit: CloseExit' in text,
      'CloseReport carries the drain exit')
check('counts-sampled-in-the-exit-decision',
      'report.undrainedDecoderReleases = inFlight' in lines
      and 'report.undrainedDecoderReleases = inFlightDecoderReleases' not in lines
      and 'assembleAndLatchReport' not in text,
      'the count the decision read is the count the report stores')
check('one-report-on-overlapping-first-closes',
      'if let latched = latchedReport {' in decide
      and 'latchedReport = report' in decide
      and text.count('latchedReport = ') == 1,
      'the guard and the latch are one locked decision')
check('cancellation-is-a-reason-not-a-throw',
      'public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {' in text
      and 'Task.isCancelled' in close
      and '.cancelled' in decide,
      'close stays non-throwing and the cancellation arrives as the reason')
sys.exit(1 if fails else 0)
