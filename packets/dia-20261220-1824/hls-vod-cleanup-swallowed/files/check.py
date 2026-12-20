#!/usr/bin/env python3
"""hls-vod-cleanup-swallowed: cleanup discards its own error and records nothing."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
H = (root / 'HLSVODSource.swift').read_text(encoding='utf-8').split('\n')
N = (root / 'NodeSourcePreparation.swift').read_text(encoding='utf-8').split('\n')
def hl(n): return H[n-1].strip()
def nl(n): return N[n-1].strip()
body = ' '.join(hl(n) for n in range(74, 90))
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('cleanup-is-a-defer', hl(75).startswith('defer { if !complete {'), 'line 75: %r' % hl(75))
check('removal-is-swallowed', 'try? FileManager.default.removeItem' in hl(75), 'line 75')
check('success-flag-set-once', sum(1 for l in H if 'complete = true' in l) == 1 and 'complete = true' in hl(87), 'lines with complete = true')
check('no-record-of-a-failed-removal', not any(w in body for w in ('cleanupFailed', 'leftBehind', 'removalFailed')), 'lines 74-89')
check('second-site-same-shape', 'try? FileManager.default.removeItem' in nl(43), 'NodeSourcePreparation.swift:43: %r' % nl(43))
check('segments-are-tracked', 'created.append(destination)' in hl(84), 'line 84: %r' % hl(84))
sys.exit(1 if fails else 0)
