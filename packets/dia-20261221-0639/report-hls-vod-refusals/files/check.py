#!/usr/bin/env python3
"""implement-hls-vod-refusal-witness: what the product names today."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
H = (root / 'HLSVODSource.swift').read_text(encoding='utf-8').split('\n')
P = (root / 'LabHLSPlaylist.swift').read_text(encoding='utf-8').split('\n')
def h(n): return H[n - first].strip()
def p(n): return P[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('the-error-cases', h(10) == 'case badURL, invalidText, unsupportedFeature, emptyPlaylist' and 'totalTooLarge' in h(11), 'lines 10/11: %r %r' % (h(10), h(11)))
check('the-byterange-refusal', '#EXT-X-BYTERANGE' in h(92) and 'unsupportedFeature' in h(92), 'line 92: %r' % h(92))
check('the-key-method-refusal', 'METHOD"] == "NONE"' in h(90) and 'unsupportedFeature' in h(90), 'line 90: %r' % h(90))
check('the-map-byterange-refusal', 'BYTERANGE"] == nil' in h(95) and 'unsupportedFeature' in h(95), 'line 95: %r' % h(95))
check('the-empty-playlist-refusal', 'emptyPlaylist' in h(85), 'line 85: %r' % h(85))
check('the-total-too-large-refusal', 'totalTooLarge' in h(110), 'line 110: %r' % h(110))
check('the-playlist-counts-failures', p(341) == 'failures += 1' and 'failures > maxFailures' in p(342), 'lines 341/342: %r %r' % (p(341), p(342)))
check('the-success-resets-the-counter', p(317) == 'failures = 0', 'line 317: %r' % p(317))
sys.exit(1 if fails else 0)
