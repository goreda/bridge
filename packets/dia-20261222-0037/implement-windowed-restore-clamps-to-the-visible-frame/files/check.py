#!/usr/bin/env python3
"""implement-windowed-restore-clamps-to-the-visible-frame: the restore path clamps, and the AppKit call keeps its shape."""
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
text = (root / 'WindowModeController.swift').read_text(encoding='utf-8')
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


guard = text.find('#if canImport(AppKit)')
clamp = text.find('public func clampedRestore(')
check('adds-clamp-is-a-pure-function-outside-the-appkit-guard',
      guard > 0 and clamp > 0 and clamp < guard,
      'clampedRestore is declared before the AppKit guard' if 0 < clamp < guard
      else 'guard at %d, clamp at %d' % (guard, clamp))

start = text.find('private func applyRestore(')
body = ''
if start >= 0:
    end = text.find('\n    }', start)
    body = text[start:end]
check('keeps-the-restore-path-clamps', 'clampedRestore(' in body,
      'applyRestore applies the clamp' if 'clampedRestore(' in body else 'applyRestore does not call the clamp')

check('keeps-setframe-call-shape',
      text.count('window.setFrame(') == 1 and 'display: true, animate: false' in text,
      'one setFrame call, display true and animate false unchanged'
      if text.count('window.setFrame(') == 1 and 'display: true, animate: false' in text
      else 'setFrame calls=%d' % text.count('window.setFrame('))
sys.exit(1 if fails else 0)
