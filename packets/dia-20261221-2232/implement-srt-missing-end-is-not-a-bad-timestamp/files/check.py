#!/usr/bin/env python3
"""implement-srt-missing-end-is-not-a-bad-timestamp: the missing end field is refused as the line's shape."""
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
packet = pathlib.Path(__file__).resolve().parent.parent
text = (root / 'SRTParser.swift').read_text(encoding='utf-8')
base = (packet / 'files' / 'slices' / 'SRTParser.swift').read_text(encoding='utf-8')
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


def tail(src, marker):
    i = src.find(marker)
    return src[i:] if i >= 0 else ''


def block(src, marker):
    i = src.find(marker)
    if i < 0:
        return ''
    out = []
    for l in src[i:].split('\n'):
        out.append(l)
        if l == '    }':
            break
    return '\n'.join(out)


check('adds-no-silent-empty-default',
      '.first.map(String.init) ?? ""' not in text and 'guard !endField.isEmpty' in text,
      'the empty end field is detected, not defaulted to ""')
check('keeps-timestamp-parser-unchanged',
      tail(text, 'static func parseTimestamp') == tail(base, 'static func parseTimestamp'),
      'parseTimestamp is byte-identical to the base')
check('keeps-error-set-unchanged',
      block(text, 'public enum ParseError') == block(base, 'public enum ParseError'),
      'the ParseError cases are byte-identical to the base')
sys.exit(1 if fails else 0)
