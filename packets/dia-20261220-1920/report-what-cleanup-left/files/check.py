#!/usr/bin/env python3
"""report-what-cleanup-left: the gap the change must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
H = (root / 'HLSVODSource.swift').read_text(encoding='utf-8')
N = (root / 'NodeSourcePreparation.swift').read_text(encoding='utf-8')
HL = H.split('\n')
def hl(n): return HL[n-1].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('cleanup-is-a-defer-over-created', hl(75) == 'defer { if !complete { for file in created { try? FileManager.default.removeItem(at: file) } } }', 'line 75: %r' % hl(75))
check('success-flag-set-once-at-87', sum(1 for l in HL if 'complete = true' in l) == 1 and 'complete = true' in hl(87), 'complete = true sites')
check('no-cleanup-record-in-the-first-path', 'cleanupLeft' not in H and 'cleanupReport' not in H, 'cleanup record identifiers in HLSVODSource.swift')
check('second-site-discards-its-error', 'try? FileManager.default.removeItem(at:directory)' in N, 'NodeSourcePreparation.swift:43')
check('no-cleanup-record-in-the-second-path', 'cleanupLeft' not in N and 'cleanupReport' not in N, 'cleanup record identifiers in NodeSourcePreparation.swift')
check('preparation-error-still-propagates', H.count('throw HLSVODSourceError') == 11 and N.count('throw SourcePreparationError') == 19, 'throw sites: hls=%d node=%d' % (H.count('throw HLSVODSourceError'), N.count('throw SourcePreparationError')))
check('segments-are-tracked', 'created.append(destination)' in H, 'created.append')
sys.exit(1 if fails else 0)
