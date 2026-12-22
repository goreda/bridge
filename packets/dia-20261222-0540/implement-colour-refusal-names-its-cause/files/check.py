#!/usr/bin/env python3
"""implement-colour-refusal-names-its-cause: every refusal names its cause, the shipped read is unchanged."""
import pathlib
import sys

root = pathlib.Path(__file__).resolve().parent.parent
src = (root / 'files' / 'candidate' / 'ASSParserColour.swift').read_text(encoding='utf-8')
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


check('adds-every-refusal-has-its-own-case',
      all(k in src for k in ('case notOverrideColour', 'case wrongLength(Int)', 'case notHexadecimal'))
      and 'guard t.count == 6 || t.count == 8 else { return .refused(.wrongLength(t.count)) }' in src,
      'no prefix, wrong length and a non-hex digit are three cases, and the length guard answers its own')

check('keeps-the-shipped-read-still-answers-nil',
      'static func parseColour(_ s: String) -> UInt32?' in src and 'return nil' in src,
      'parseColour keeps its signature and answers nil for every refusal')

check('keeps-the-accepted-value-is-unchanged',
      'let aa: UInt32 = t.count <= 6 ? 0 : (v >> 24) & 0xff' in src
      and '(aa << 24) | (rr << 16) | (gg << 8) | bb' in src,
      'the packed AARRGGBB value is the shipped one')
sys.exit(1 if fails else 0)
