#!/usr/bin/env python3
"""report-close-cancellation: the gap the change must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
T = (root / 'DecodedFrameLeaseBridge.swift').read_text(encoding='utf-8').split('\n')
def line(n): return T[n-1].strip()
report = ' '.join(line(n) for n in range(36, 47))
loop = ' '.join(line(n) for n in range(263, 270))
fields = [line(n) for n in range(36, 47) if line(n).startswith('public var')]
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('close-is-async-and-nonthrowing', line(258) == 'public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {', 'line 258')
check('report-has-five-stored-fields', len(fields) == 5, 'fields=%d' % len(fields))
check('no-cancellation-field', 'cancel' not in report.lower(), 'CloseReport lines 36-46')
check('undrained-count-is-a-field', any('undrainedDecoderReleases' in f for f in fields), 'CloseReport fields')
check('sleep-swallows-cancellation', line(267) == 'try? await Task.sleep(nanoseconds: 1_000_000)', 'line 267: %r' % line(267))
check('loop-has-no-cancellation-exit', 'isCancelled' not in loop and 'checkCancellation' not in loop, 'lines 263-269')
check('report-is-latched', 'latchedReport = report' in line(88), 'line 88: %r' % line(88))
sys.exit(1 if fails else 0)
