#!/usr/bin/env python3
"""implement-command-refusal-truth: the gap the implementation must close."""
import pathlib, re, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'PhotonSharpRuntime.swift').read_text(encoding='utf-8').split('\n')
def line(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('the-doc-promises-a-throw', 'Bad/unsupported values throw' in line(102) and 'no-oping' in line(103), 'lines 102-103')
check('amount-without-a-value-returns-true', line(111) == 'case "photon-sharp-amount":if let value { factor=clamp(value,0.05,128) }', 'line 111: %r' % line(111))
check('set-global-guards-and-returns-true', 'guard let value else{return true}' in line(112), 'line 112: %r' % line(112))
check('halo-texture-fine-guard-the-value', all('guard let value else{return true}' in line(n) for n in (117, 118, 119)), 'lines 117-119')
check('medium-coarse-content-adapt-guard-the-value', all('guard let value else{return true}' in line(n) for n in (120, 121, 122)), 'lines 120-122')
check('temporal-mode-returns-before-the-update', 'temporalMode=value != 0 ? 1:0;return true' in line(123), 'line 123: %r' % line(123))
check('the-shared-update-call', line(126) == 'update(now);return true', 'line 126: %r' % line(126))
check('fine-coarse-has-a-default', 'value ?? 0.5' in line(113), 'line 113: %r' % line(113))
check('noise-gate-has-a-default', 'value ?? 0.1' in line(114), 'line 114: %r' % line(114))
check('an-unknown-name-answers-false', line(124) == 'default:return false', 'line 124: %r' % line(124))
keys = set()
for n in range(130, 142):
    for m in re.finditer(r'\"([A-Z_]+)\":', line(n)):
        keys.add(m.group(1))
check('parameters-keys-are-nineteen', len(keys) == 19, '%d distinct keys: %s' % (len(keys), ','.join(sorted(keys))))
sys.exit(1 if fails else 0)
