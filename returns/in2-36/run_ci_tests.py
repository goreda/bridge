#!/usr/bin/env python3
# Tests for ci/layer-check.sh (in2-20). Python 3 stdlib only. Prints each case with its exit code.
import os, subprocess, sys, tempfile
fails = 0
def sh(args, env=None):
    e = dict(os.environ); e.update(env or {})
    p = subprocess.run(["sh", "ci/layer-check.sh", *args], capture_output=True, text=True, env=e)
    return p.returncode, p.stdout, p.stderr
def check(c, n):
    global fails
    print(("PASS " if c else "FAIL ") + n)
    if not c: fails += 1
rows = []
# 1 clean fixture
rc, out, err = sh(["fixture-clean/Package.swift", "fixture-clean/LAYER-MAP.md"])
rows.append(("clean fixture", rc))
check(rc == 0, "clean fixture: exit 0")
check("--- FAIL list\n(none)" in out and "--- WARN list\n(none)" in out and "FAIL=0" in out, "clean fixture: FAIL and WARN lists print (none)")
# 2 upward edge: FAIL printed, exit 0
rc, out, err = sh(["fixture-r3/Package.swift", "fixture-r3/LAYER-MAP.md"])
rows.append(("fixture with upward edges", rc))
check(rc == 0, "upward-edge fixture: exit 0 (report-only)")
check(out.count("\nFAIL ") == 2 and "Low(L1) -> High(L3)" in out and "Low(L1) -> High2(L3)" in out, "upward-edge fixture: both FAIL lines printed")
check("WARN " in out and "unmapped library target Stray" in out, "upward-edge fixture: WARN list printed")
# 3 missing map: exit 2
rc, out, err = sh(["fixture-clean/Package.swift", "fixture-clean/NO-SUCH-MAP.md"])
rows.append(("missing map", rc))
check(rc == 2 and "layer map not found" in err and out == "", "missing map: exit 2, message on stderr, nothing on stdout")
# extra cases
rc, out, err = sh(["fixture-clean/NoPackage.swift", "fixture-clean/LAYER-MAP.md"])
rows.append(("missing Package.swift", rc))
check(rc == 2 and "Package.swift not found" in err, "missing Package.swift: exit 2")
rc, out, err = sh(["fixture-clean/Package.swift"])
rows.append(("missing argument", rc))
check(rc == 2 and "usage" in err, "one argument only: exit 2 with usage")
rc, out, err = sh(["fixture-clean/Package.swift", "fixture-clean/LAYER-MAP.md"], {"LAYER_CHECK_PY": "/no/such/layer_check.py"})
rows.append(("missing layer_check.py", rc))
check(rc == 2 and "missing layer_check.py" in err, "missing layer_check.py: exit 2")
with tempfile.TemporaryDirectory() as d:
    crash = os.path.join(d, "crash.py")
    open(crash, "w").write("raise RuntimeError('boom')\n")
    rc, out, err = sh(["fixture-clean/Package.swift", "fixture-clean/LAYER-MAP.md"], {"LAYER_CHECK_PY": crash})
    rows.append(("script crashes", rc))
    check(rc == 2 and "crashed (exit 1)" in err and "boom" in err, "layer_check.py crashes (traceback, exit 1): wrapper exits 2 and shows the error")
    quiet = os.path.join(d, "quiet.py")
    open(quiet, "w").write("print('hello')\n")
    rc, out, err = sh(["fixture-clean/Package.swift", "fixture-clean/LAYER-MAP.md"], {"LAYER_CHECK_PY": quiet})
    rows.append(("script prints no SUMMARY", rc))
    check(rc == 2 and "no SUMMARY" in err, "script exits 0 but prints no SUMMARY: wrapper exits 2")
    # a script that would fail the build in default mode must still exit 0 here: proven by case 2.
# r4 (in2-36): the wrapper with the new exit codes of layer_check.py
rc, out, err = sh(["fixture-zero/Package.swift", "fixture-zero/LAYER-MAP.md"])
rows.append(("zero parsed edges (F2)", rc))
check(rc == 2 and "parse gave nothing usable" in err and "zero Package.swift edges" in err and out == "", "wrapper: zero parsed edges: exit 2, the WARN line on stderr, nothing on stdout")
rc, out, err = sh(["fixture-skipped/Package.swift", "fixture-skipped/LAYER-MAP.md"])
rows.append(("skipped elements (F2)", rc))
check(rc == 2 and "element not read" in err, "wrapper: skipped elements: exit 2")
with tempfile.TemporaryDirectory() as d:
    crash3 = os.path.join(d, "crash3.py")
    open(crash3, "w").write("import sys\nprint('layer_check: crashed: boom', file=sys.stderr)\nsys.exit(3)\n")
    rc, out, err = sh(["fixture-clean/Package.swift", "fixture-clean/LAYER-MAP.md"], {"LAYER_CHECK_PY": crash3})
    rows.append(("script exits 3 (F9)", rc))
    check(rc == 2 and "crashed (exit 3)" in err and "boom" in err, "wrapper: script exit 3 (crash): exit 2 and the one-line message shown")
print("")
print("case                          exit")
for n, rc in rows: print(f"{n:<29} {rc}")
print("ALL PASS" if fails == 0 else f"FAILURES={fails}")
sys.exit(1 if fails else 0)
