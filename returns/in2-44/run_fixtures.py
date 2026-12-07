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
# ===== r4 (in2-36): one new check per finding, plus the exit-code table =====
import re
def run_full(*a):
    p = subprocess.run([sys.executable, "layer_check.py", *a], capture_output=True, text=True)
    return p.returncode, p.stdout, p.stderr
table = []
# F1: a clean tree gives exit 0 and FAIL=0 (the green path), default mode
rc, out, err = run_full("fixture-clean", "--layer-map", "fixture-clean/LAYER-MAP.md")
table.append(("F1 clean tree, default mode", rc))
check(rc == 0 and "FAIL=0" in out and "packageEdges=" in out and "packageEdges=0" not in out and not any(l.startswith("FAIL ") for l in out.splitlines()), "F1 clean fixture: exit 0, FAIL=0, edges were read")
rc, out, err = run_full("fixture-clean", "--layer-map", "fixture-clean/LAYER-MAP.md", "--report-only")
table.append(("F1 clean tree, report-only", rc))
# F2: zero edges and skipped elements exit 2 with a WARN naming the problem
rc, out, err = run_full("fixture-zero", "--layer-map", "fixture-zero/LAYER-MAP.md")
L = out.splitlines()
table.append(("F2 zero parsed edges", rc))
check(rc == 2 and any(l.startswith("WARN ") and "zero Package.swift edges" in l for l in L) and "packageEdges=0" in out, "F2 zero parsed edges: WARN and exit 2")
rc, out, err = run_full("fixture-zero", "--layer-map", "fixture-zero/LAYER-MAP.md", "--report-only")
table.append(("F2 zero edges, report-only", rc))
check(rc == 2, "F2 zero parsed edges: exit 2 also under --report-only")
rc, out, err = run_full("fixture-skipped", "--layer-map", "fixture-skipped/LAYER-MAP.md")
L = out.splitlines()
table.append(("F2 skipped elements", rc))
sk = [l for l in L if l.startswith("WARN ") and "parse: element not read" in l]
check(rc == 2 and len(sk) == 2 and any("Package.swift:9:" in l for l in sk) and any("Package.swift:10:" in l for l in sk) and "packageEdges=1" in out, "F2 skipped elements: two WARN lines with their lines (9, 10), exit 2, the one real edge still read")
# F3: products one item per line does not hide the targets array
rc, out, err = run_full("fixture-anchor", "--layer-map", "fixture-anchor/LAYER-MAP.md")
L = out.splitlines()
table.append(("F3 products reformatted", rc))
check(rc == 1 and "packageEdges=3" in out and any(l.startswith("FAIL ") and "Low(L1) -> High(L3)" in l for l in L), "F3 targets array anchored on Package(...): products reformatted, 3 edges read, upward edge found")
# F8: FAIL and WARN cite the real line
pk = open("fixture-r3/Package.swift").read().splitlines()
dep_line = 1 + next(i for i, l in enumerate(pk) if '"High2"' in l and 'condition' in l)
stray_line = 1 + next(i for i, l in enumerate(pk) if 'name: "Stray"' in l)
rc, out, err = run_full("fixture-r3", "--layer-map", "fixture-r3/LAYER-MAP.md")
L = out.splitlines()
fl = [l for l in L if l.startswith("FAIL ")]; wl = [l for l in L if l.startswith("WARN ") and "Stray" in l]
table.append(("F8 real line numbers", rc))
check(len(fl) == 2 and all(f"Package.swift:{dep_line}:" in l for l in fl) and len(wl) == 1 and f"Package.swift:{stray_line}:" in wl[0], f"F8 FAIL cite line {dep_line} (the dependency list), WARN cites line {stray_line} (the element)")
check(not any("Package.swift:1:" in l for l in fl + wl), "F8 no FAIL or WARN cites the placeholder line 1")
# F9: a crash is exit 3 with one stderr line, not exit 1
rc, out, err = run_full("fixture-clean", "--layer-map", "fixture-clean/NO-SUCH-MAP.md")
table.append(("F9 crash (map unreadable)", rc))
check(rc == 3 and err.startswith("layer_check: crashed: FileNotFoundError") and err.count("\n") == 1 and "Traceback" not in err, "F9 crash: exit 3, one line on stderr, no traceback")
rc, out, err = run_full("fixture-r3", "--layer-map", "fixture-r3/LAYER-MAP.md")
table.append(("FAIL present, default", rc))
rc, out, err = run_full("fixture-r3", "--layer-map", "fixture-r3/LAYER-MAP.md", "--report-only")
table.append(("FAIL present, report-only", rc))
# ===== r5 (in2-44): --read-plugin-binary, default off =====
for kind, d, nm in (("plugin", "fixture-plugin", "Gen"), ("binaryTarget", "fixture-binary", "Blob")):
    rc_off, out_off, _ = run_full(d, "--layer-map", d + "/LAYER-MAP.md")
    rc_on, out_on, _ = run_full(d, "--layer-map", d + "/LAYER-MAP.md", "--read-plugin-binary")
    table.append((f"R5 {kind}, option off", rc_off))
    table.append((f"R5 {kind}, option on", rc_on))
    check(rc_off == 2 and any(l.startswith("WARN ") and "element not read" in l and "." + kind in l for l in out_off.splitlines()),
          f"R5 {kind}: option off (default) keeps the r4 behaviour: WARN element not read, exit 2")
    check(rc_on == 0 and not any("element not read" in l for l in out_on.splitlines()) and any(f"unmapped library target {nm} ({kind})" in l for l in out_on.splitlines()) and "FAIL=0" in out_on,
          f"R5 {kind}: option on reads the element (no parse WARN, exit 0, FAIL=0)")
rc_s, out_s, _ = run_full("fixture-skipped", "--layer-map", "fixture-skipped/LAYER-MAP.md", "--read-plugin-binary")
table.append(("R5 skipped fixture, option on", rc_s))
check(rc_s == 0 and "element not read" not in out_s, "R5 fixture-skipped (plugin and binary together) reads clean with the option on")
print("")
print("case                               exit")
for n, c in table: print(f"{n:<34} {c}")
print("ALL PASS" if fails == 0 else f"FAILURES={fails}")
sys.exit(1 if fails else 0)
