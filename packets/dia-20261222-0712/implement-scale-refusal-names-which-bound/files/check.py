#!/usr/bin/env python3
"""implement-scale-refusal-names-which-bound: each refusal names its bound; the shipped read is unchanged."""
import pathlib
import sys

root = pathlib.Path(__file__).resolve().parent.parent
src = '\n'.join(l[1:] for l in (root / 'files' / 'card.patch').read_text(encoding='utf-8').splitlines() if (l.startswith('+') and not l.startswith('+++')) or (l.startswith(' ') and not l.startswith('---')))
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


check('adds-each-bound-refusal-has-its-own-case',
      'public enum ScaleRefusal' in src
      and 'case nonFiniteInput' in src and 'case nonFiniteTarget' in src
      and 'case belowMinimum(Double)' in src and 'case aboveMaximum(Double)' in src
      and 'guard target >= minScale else { return .refused(.belowMinimum(target)) }' in src
      and 'guard target <= maxScale else { return .refused(.aboveMaximum(target)) }' in src,
      'the minimum and the maximum refuse separately, each carrying the target it saw')

check('keeps-the-shipped-read-answers-nil',
      'public static func adjustedScale(current: Double, delta: Double, reset: Bool) -> Double?' in src
      and 'if case .scale(let value) = adjustedScaleOutcome(current: current, delta: delta, reset: reset) { return value }\n        return nil' in src,
      'adjustedScale keeps its signature and answers nil for a refusal')

check('keeps-the-accepted-target-is-the-same-arithmetic',
      'let target = reset ? defaultScale : current + delta' in src,
      'the accepted target is the shipped arithmetic, not a clamp')
sys.exit(1 if fails else 0)
