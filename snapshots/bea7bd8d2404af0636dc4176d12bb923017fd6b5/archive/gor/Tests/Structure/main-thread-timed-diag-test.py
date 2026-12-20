#!/usr/bin/env python3
# Tests/Structure/main-thread-timed-diag-test.py
# Purpose: MainThreadDiag gains per-name timing (timed[...]) with fixed memory and log size; the VB fan-out and syncOverlay's Space-follow call are timed.
# Uses: python3 + swiftc (Linux). usage: <Diag.swift> <VariationBroadcaster.swift> <AppDelegate.swift>. Compiles the accumulator between its BEGIN/END markers. Not run on Mac/native.
import re, subprocess, sys, tempfile
if len(sys.argv) < 4:
    print('NOT_RUN main-thread-timed-diag-test.py: needs <Diag.swift> <VariationBroadcaster.swift> <AppDelegate.swift>, so nothing was measured'); sys.exit(3)
d, v, a = (open(p).read() for p in sys.argv[1:4]); fails = 0
def ok(c, m):
    global fails; print(('PASS ' if c else 'FAIL ') + m); fails += 0 if c else 1
m = re.search(r'// BEGIN TimedSectionAccumulator.*?\n(.*?)// END TimedSectionAccumulator', d, re.S)
ok(bool(m), 'Diag.swift has TimedSectionAccumulator')
ok('static func time<T>' in d and 'timed[%@]' in d and 'timed.drain()' in d, 'MainThreadDiag.time exists and the report prints timed[...]')
ok('MainThreadDiag.time(entry.site)' in v and 'entry.block()' in v, 'VB fan-out times each listener by site')
ok('MainThreadDiag.time("syncOverlay.space")' in a, 'syncOverlay Space-follow call is timed')
if m:
    main = '''import Foundation
var fails = 0; func ok(_ c: Bool, _ s: String) { print((c ? "PASS " : "FAIL ") + s); if !c { fails += 1 } }
var t = TimedSectionAccumulator()
ok(t.drain() == "" && t.isEmpty, "empty drains to empty string")
t.add("a", seconds: 0.010); t.add("a", seconds: 0.005); t.add("b", seconds: 0.020)
ok(t.drain() == "b=20.0ms/1 a=15.0ms/2", "sorted by total time: " + "b a")
ok(t.isEmpty, "drain clears")
for i in 0..<10000 { t.add("site\\(i)", seconds: 0.001) }
let s = t.drain()
ok(s.split(separator: " ").count == TimedSectionAccumulator.topN, "10000 distinct names report only top \\(TimedSectionAccumulator.topN)")
ok(s.utf8.count < 700, "summary bounded: \\(s.utf8.count) bytes")
for i in 0..<200 { t.add("n\\(i)", seconds: Double(i) * 0.001) }
let s2 = t.drain(); ok(s2.contains("other="), "names beyond the cap fold into other")
t.add(String(repeating: "x", count: 500), seconds: 0.001)
ok(t.drain().utf8.count < 100, "long name is cut")
t.add("neg", seconds: -1); t.add("nan", seconds: .nan); ok(t.isEmpty, "negative and NaN durations ignored")
print(fails == 0 ? "all passed" : "\\(fails) check(s) failed"); exit(fails == 0 ? 0 : 1)
'''
    dd = tempfile.mkdtemp()
    open(dd + '/body.swift', 'w').write('import Foundation\n' + m.group(1)); open(dd + '/main.swift', 'w').write(main)
    if not __import__('shutil').which('swiftc'):
        print('NOT_RUN %s: no swiftc on this host, so nothing was measured' % __import__('os').path.basename(__file__)); sys.exit(3)
    r = subprocess.run(['swiftc', '-O', dd + '/body.swift', dd + '/main.swift', '-o', dd + '/t'], capture_output=True, text=True)
    ok(r.returncode == 0, 'accumulator compiles on Linux ' + r.stderr[:300])
    if r.returncode == 0:
        r = subprocess.run([dd + '/t'], capture_output=True, text=True); print(r.stdout, end=''); ok(r.returncode == 0, 'behaviour checks')
print('FAIL' if fails else 'PASS'); sys.exit(1 if fails else 0)
