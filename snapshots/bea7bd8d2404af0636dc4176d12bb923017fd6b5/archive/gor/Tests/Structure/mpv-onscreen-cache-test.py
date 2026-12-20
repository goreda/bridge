#!/usr/bin/env python3
# Tests/Structure/mpv-onscreen-cache-test.py
# Purpose: syncOverlay must not list every on-screen window each tick: MpvOnScreenCache reuses the answer for the ttl, drops it on invalidate/pid change.
# Uses: python3 + swiftc (Linux). usage: test_mpv_onscreen_cache.py <Windowing.swift> <AppDelegate.swift>. Compiles the struct between its BEGIN/END markers; not run on Mac/native.
import re, subprocess, sys, tempfile, os
if len(sys.argv) < 3:
    print('NOT_RUN mpv-onscreen-cache-test.py: needs <Windowing.swift> <AppDelegate.swift>, so nothing was measured'); sys.exit(3)
w = open(sys.argv[1]).read(); a = open(sys.argv[2]).read(); fails = 0
def ok(c, m):
    global fails; print(('PASS ' if c else 'FAIL ') + m); fails += 0 if c else 1
m = re.search(r'// BEGIN MpvOnScreenCache.*?\n(.*?)// END MpvOnScreenCache', w, re.S)
ok(bool(m), 'Windowing.swift has MpvOnScreenCache')
ok('mpvOnScreenCached(pid: pid)' in a and 'OverlaySpaceGate.mpvOnScreen(pid: pid)' not in a, 'syncOverlay uses the cached probe')
ok(w.count('invalidateOnScreenCache()') >= 3, 'space change invalidates before every handler call')
if m:
    main = '''import Foundation
var fails = 0; func ok(_ c: Bool, _ s: String) { print((c ? "PASS " : "FAIL ") + s); if !c { fails += 1 } }
var c = MpvOnScreenCache(); var calls = 0; var answer = true
func p() -> Bool { calls += 1; return answer }
ok(c.lookup(now: 100, pid: 7, ttl: 0.5, probe: p) == true && calls == 1, "first call probes")
for i in 1...50 { _ = c.lookup(now: 100 + Double(i) * 0.008, pid: 7, ttl: 0.5, probe: p) }
ok(calls == 1, "50 calls in 0.4 s (60 Hz boost) probe once")
answer = false
ok(c.lookup(now: 100.3, pid: 7, ttl: 0.5, probe: p) == true && calls == 1, "cached value held inside ttl")
ok(c.lookup(now: 100.6, pid: 7, ttl: 0.5, probe: p) == false && calls == 2, "refreshes after ttl")
answer = true; c.invalidate()
ok(c.lookup(now: 100.61, pid: 7, ttl: 0.5, probe: p) == true && calls == 3, "invalidate forces a probe")
ok(c.lookup(now: 100.62, pid: 8, ttl: 0.5, probe: p) == true && calls == 4, "pid change probes")
ok(c.lookup(now: 50, pid: 8, ttl: 0.5, probe: p) == true && calls == 5, "clock going backwards probes")
// 7.7 Hz idle tick (0.13 s) for 60 s
var c2 = MpvOnScreenCache(); var n = 0
for i in 0..<462 { _ = c2.lookup(now: Double(i) * 0.13, pid: 7, ttl: 0.5) { n += 1; return true } }
print("idle 60s: 462 ticks -> \\(n) window-list probes")
ok(n <= 130, "idle probes cut from 462 to <= 130 per minute")
print(fails == 0 ? "all passed" : "\\(fails) check(s) failed"); exit(fails == 0 ? 0 : 1)
'''
    d = tempfile.mkdtemp()
    open(d + '/body.swift', 'w').write('import Foundation\n' + m.group(1))
    open(d + '/main.swift', 'w').write(main)
    if not __import__('shutil').which('swiftc'):
        print('NOT_RUN %s: no swiftc on this host, so nothing was measured' % __import__('os').path.basename(__file__)); sys.exit(3)
    r = subprocess.run(['swiftc', '-O', d + '/body.swift', d + '/main.swift', '-o', d + '/t'], capture_output=True, text=True)
    ok(r.returncode == 0, 'struct compiles on Linux ' + r.stderr[:200])
    if r.returncode == 0:
        r = subprocess.run([d + '/t'], capture_output=True, text=True); print(r.stdout, end=''); ok(r.returncode == 0, 'behaviour checks')
print('FAIL' if fails else 'PASS'); sys.exit(1 if fails else 0)
