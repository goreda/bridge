#!/usr/bin/env python3
# Fixture checks for layer_check.py r3. Python 3 stdlib only. One PASS/FAIL line per check.
import subprocess, sys
fails = 0
def run(*a):
    p = subprocess.run([sys.executable, "layer_check.py", *a], capture_output=True, text=True)
    return p.returncode, p.stdout
def check(c, n):
    global fails
    print(("PASS " if c else "FAIL ") + n)
    if not c: fails += 1
F = "fixture-r3"; M = F + "/LAYER-MAP.md"
rc, out = run(F, "--layer-map", M)
L = out.splitlines()
fl = [l for l in L if l.startswith("FAIL ")]; wl = [l for l in L if l.startswith("WARN ")]
check(rc == 1, "default mode exits 1 when FAIL present")
check(any("Low(L1) -> High(L3)" in l and "[conditioned]" in l for l in fl), "conditioned upward edge counted as FAIL")
check(any("Low(L1) -> High2(L3)" in l for l in fl), "upward edge AFTER a conditioned dependency still read")
check(len(fl) == 2, f"exactly the two upward edges FAIL (got {len(fl)})")
check(not any("CoreTests" in l or "tool(" in l for l in fl), "test and executable targets depending upward do not FAIL")
check(any("CoreTests(?) -> High(L3) [exempt testTarget]" in l for l in L), "exempt testTarget edge is printed, marked exempt")
check(any("tool(?) -> High(L3) [cond] [exempt executableTarget]" in l for l in L), "conditioned exempt executable edge printed")
check(any("unmapped library target Stray" in l for l in wl), "unmapped library target warns")
check(not any("CoreTests" in l or "tool" in l for l in wl), "test and executable targets never warn as unmapped")
check(not any("GorAVAudioClockSwift" in l for l in wl), "alias GorAVAudioClockSwift -> L2 does not warn")
check(any("GorAVAudioClockSwift(L2) -> Low(L1)" in l for l in L), "alias target carries L2 and its down edge is checked")
check(not any(l.strip().startswith("GorAVLab:") for l in L) and any("GorAVLab" in l for l in L if l.startswith("INFO")), "GorAVLab dropped from the table, INFO line names it")
check(any("conditionedEdges=2" in l for l in L), "summary counts 2 conditioned edges (Low->High, tool->High)")
rc2, out2 = run(F, "--layer-map", M, "--report-only")
L2 = out2.splitlines()
check(rc2 == 0, "report-only exits 0")
check(sum(1 for l in L2 if l.startswith("FAIL ")) == 2, "report-only still prints both FAIL lines")
check(any(l.startswith("REPORT-ONLY:") for l in L2), "report-only prints its marker line")
rc3, out3 = run("fixture")
check(rc3 == 1 and "FAIL" in out3 and "packageEdges=2" in out3, "header-mode fixture (r2) unchanged: exit 1, 2 FAIL")
print("ALL PASS" if fails == 0 else f"FAILURES={fails}")
sys.exit(1 if fails else 0)
