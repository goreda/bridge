#!/usr/bin/env python3
# Tests/Structure/iptv-listener-lifetime-test.py
# Purpose: every VariationBroadcaster listener registered by an NSView class in IPTV.swift passes weakLifetime: self, so the
#          broadcaster skips it while the view is hidden (owner log 195529: IPTV.swift:2064 ran 405661 times in 43 min of magnet playback).
# Uses: python3 only; usage: test_iptv_listener_lifetime.py <path/to/IPTV.swift>. Linux text check, not run on Mac/native.
import re, sys
src = open(sys.argv[1]).read()
calls = [m for m in re.finditer(r'VariationBroadcaster\.shared\.addListener\(?([^{]*)\{', src)]
bad = []
for m in calls:
    line = src.count('\n', 0, m.start()) + 1
    if 'weakLifetime: self' not in m.group(1): bad.append(line)
print('addListener calls:', len(calls), 'without weakLifetime: self at lines', bad)
ok = len(calls) >= 8 and not bad
print('PASS' if ok else 'FAIL'); sys.exit(0 if ok else 1)
