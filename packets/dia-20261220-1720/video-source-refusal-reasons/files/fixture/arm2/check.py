#!/usr/bin/env python3
"""video-source-refusal-reasons: every refused replacement answers the same bare false.

Usage: check.py <dir holding PlaybackCore.swift>
Exit 0 only if every CHECK passes.
"""
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
src = (root / 'PlaybackCore.swift').read_text(encoding='utf-8')
L = src.split('\n')
fails = 0

def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))

start = next(i for i, l in enumerate(L) if l.strip().startswith('public func replaceVideoSource('))
end = next(i for i in range(start, len(L)) if L[i].strip() == 'return true')
body = L[start:end + 1]
check('entry-point-at-823', start + 1 == 823, 'line %d' % (start + 1))
header = ' '.join(l.strip() for l in L[start:start + 4])
check('answers-a-bool', 'async -> Bool {' in header, 'return type in the header: %s' % ('async -> Bool {' in header))
refusals = [start + 1 + i for i, l in enumerate(body) if 'return false' in l]
check('seven-bare-refusals', len(refusals) == 7, 'sites=%s' % refusals)
check('no-named-refusal-type-in-the-body',
      not any(('Error' in l or 'Result<' in l) for l in body),
      'no error type and no Result in the entry point body')
guards = [l for l in body if l.strip().startswith('guard ')]
check('five-guards-and-two-catches', len(guards) == 5 and sum(1 for l in body if l.strip().startswith('catch')) == 2,
      'guards=%d catches=%d' % (len(guards), sum(1 for l in body if l.strip().startswith('catch'))))
check('the-success-return-is-a-bare-true', L[end].strip() == 'return true', 'line %d' % (end + 1))
sys.exit(1 if fails else 0)
