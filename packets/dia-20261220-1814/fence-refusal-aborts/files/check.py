#!/usr/bin/env python3
"""fence-refusal-aborts: the fence's only answer to a refused cell is to abort."""
import pathlib, sys
import re
root = pathlib.Path(sys.argv[1])
T = (root / 'TimingLedger.swift').read_text(encoding='utf-8').split('\n')
def line(n): return T[n-1].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('init-is-nonthrowing', line(312) == 'public init() {', 'line 312: %r' % line(312))
check('refusal-is-fatal', 'fatalError(' in line(316), 'line 316: %r' % line(316))
check('guard-has-one-else', line(315).startswith('guard let cell = AtomicU64(1)') and line(315).endswith('else {'), 'line 315: %r' % line(315))
check('no-fallback-assignment-in-refusal', not any('self.cell' in line(n) or 'self.fenced' in line(n) for n in (316, 317)), 'lines 316-317')
check('no-throwing-constructor', not any(re.search(r'init\s*\([^)]*\)\s*throws', l) for l in T), 'init declarations carrying throws')
check('class-declares-sendable-waiver', 'GenerationFence: @unchecked Sendable' in line(307), 'line 307: %r' % line(307))
sys.exit(1 if fails else 0)
