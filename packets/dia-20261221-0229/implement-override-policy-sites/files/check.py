#!/usr/bin/env python3
"""implement-override-policy-sites: the gap the implementation must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
C = (root / 'SubtitleController.swift').read_text(encoding='utf-8').split('\n')
S = (root / 'SubtitleSidecarSession.swift').read_text(encoding='utf-8')
def cl(n): return C[n-1].strip()
sites = [i + 1 for i, l in enumerate(S.split('\n')) if 'SubtitleController(' in l]
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('policy-is-a-property', cl(41) == 'public let overridePolicy: SubtitleOverridePolicy?', 'line 41: %r' % cl(41))
check('initialiser-defaults-to-nil', cl(43) == 'public init(overridePolicy: SubtitleOverridePolicy? = nil) {', 'line 43: %r' % cl(43))
check('policy-feeds-the-content-id-twice', cl(50).count('overridePolicy: overridePolicy') == 1 and cl(57).count('overridePolicy: overridePolicy') == 1, 'lines 50/57')
check('three-construction-sites', sites == [23, 49, 164], 'sites=%r' % sites)
check('third-site-is-inside-close', 'public func close()' in S.split('\n')[160], 'line 161')
check('no-site-passes-an-argument', S.count('SubtitleController()') == 3, 'bare constructions=%d' % S.count('SubtitleController()'))
check('session-has-no-policy', 'overridePolicy' not in S, 'overridePolicy in the session=%d' % S.count('overridePolicy'))
sys.exit(1 if fails else 0)
