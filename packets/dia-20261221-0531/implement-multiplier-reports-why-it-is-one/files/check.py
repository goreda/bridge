#!/usr/bin/env python3
"""implement-multiplier-reports-why-it-is-one: the gap the implementation must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'PhotonSharpRuntime.swift').read_text(encoding='utf-8').split('\n')
text = '\n'.join(T)
def line(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('the-heights-are-stored', line(55) == 'self.sourceHeight=sourceHeight;self.outputHeight=outputPictureHeight', 'line 55: %r' % line(55))
check('the-multiplier-is-public', line(57) == 'public var multiplier:Double {', 'line 57: %r' % line(57))
check('the-guard-answers-one', line(58) == 'guard adaptive,let sh=sourceHeight,let oh=outputHeight else { return 1 }', 'line 58: %r' % line(58))
check('the-clamp-is-silent', line(59).startswith('var m=clamp(sqrt(oh/sh),0.5,2)'), 'line 59: %r' % line(59))
check('the-small-source-cap', line(60) == 'if sh<720 { m=min(m,0.675) }', 'line 60: %r' % line(60))
check('the-adaptive-flag-is-a-plain-setter', line(76) == 'public mutating func setAdaptive(_ value:Bool) { adaptive=value }', 'line 76: %r' % line(76))
check('no-answer-distinguishes-the-cases', 'multiplierState' not in text, 'multiplierState occurrences: %d' % text.count('multiplierState'))
sys.exit(1 if fails else 0)
