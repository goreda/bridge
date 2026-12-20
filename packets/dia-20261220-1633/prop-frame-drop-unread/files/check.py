#!/usr/bin/env python3
"""prop-frame-drop-unread: two counters the surface carries and nothing publishes.

Usage: check.py <dir holding ObservationSurface.swift and scan.tsv>
Exit 0 only if every CHECK passes.
"""
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
ob = (root / 'ObservationSurface.swift').read_text(encoding='utf-8')
O = ob.split('\n')
scan = [l.split('\t') for l in (root / 'scan.tsv').read_text(encoding='utf-8').splitlines() if l.strip()]
fails = 0

def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))

check('frame-drop-count-case-at-39',
      len(O) > 38 and O[38].strip() == 'case frameDropCount = "frame-drop-count"',
      'line 39: %r' % (O[38].strip() if len(O) > 38 else ''))
check('decoder-frame-drop-count-case-at-40',
      len(O) > 39 and O[39].strip() == 'case decoderFrameDropCount = "decoder-frame-drop-count"',
      'line 40: %r' % (O[39].strip() if len(O) > 39 else ''))
cases = [l.strip() for l in O[24:45] if l.strip().startswith('case ')]
check('surface-carries-twenty-cases', len(cases) == 20, 'cases=%d' % len(cases))
check('each-name-occurs-once-in-this-file',
      ob.count('frameDropCount') == 1 and ob.count('decoderFrameDropCount') == 1,
      'frameDropCount=%d, decoderFrameDropCount=%d'
      % (ob.count('frameDropCount'), ob.count('decoderFrameDropCount')))
check('scan-has-two-hits', len(scan) == 2, 'rows=%d' % len(scan))
check('scan-hits-are-the-two-case-lines',
      [r[1] for r in scan] == ['39', '40'] and all(r[0].endswith('ObservationSurface.swift') for r in scan),
      'lines=%s' % [r[1] for r in scan])
check('no-publish-call-names-them',
      not any(('.frameDropCount' in l or '.decoderFrameDropCount' in l) for l in O),
      'a member reference other than the case declaration: %s'
      % [i + 1 for i, l in enumerate(O) if '.frameDropCount' in l or '.decoderFrameDropCount' in l])
sys.exit(1 if fails else 0)
