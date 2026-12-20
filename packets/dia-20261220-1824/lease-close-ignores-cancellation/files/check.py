#!/usr/bin/env python3
"""lease-close-ignores-cancellation: the drain swallows cancellation."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
T = (root / 'DecodedFrameLeaseBridge.swift').read_text(encoding='utf-8').split('\n')
def line(n): return T[n-1].strip()
loop = ' '.join(line(n) for n in range(263, 270))
report = ' '.join(line(n) for n in range(36, 47))
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('close-is-async-and-nonthrowing', line(258) == 'public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {', 'line 258: %r' % line(258))
check('loop-exits-on-zero-or-deadline', 'if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }' in line(266), 'line 266: %r' % line(266))
check('only-await-swallows-cancellation', line(267) == 'try? await Task.sleep(nanoseconds: 1_000_000)', 'line 267: %r' % line(267))
check('no-cancellation-check-in-the-loop', 'isCancelled' not in loop and 'checkCancellation' not in loop, 'lines 263-269')
check('report-has-no-cancelled-field', 'cancel' not in report.lower(), 'CloseReport lines 36-46')
check('report-carries-the-undrained-count', 'undrainedDecoderReleases' in report, 'CloseReport lines 36-46')
sys.exit(1 if fails else 0)
