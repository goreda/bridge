#!/usr/bin/env python3
# The widened import gate, measured on the tree it names: bea7bd8d's Sources with the d13661aba overlay and the d13661aba tools.
import hashlib, json, os, re, shutil, subprocess, sys, tempfile
root = sys.argv[1]
T1 = os.path.join(root, "snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5")
T2 = os.path.join(root, "snapshots/d13661aba-imports")
T3 = os.path.join(root, "snapshots/d13661aba-imports-sources")
for d in (T1, T2, T3):
    if not os.path.isdir(d):
        print("SCOPE missing capture %s" % d); sys.exit(1)
findings = 0
stage = tempfile.mkdtemp()
for name in os.listdir(T1):
    src = os.path.join(T1, name)
    if os.path.isdir(src):
        shutil.copytree(src, os.path.join(stage, name))
    else:
        shutil.copy2(src, os.path.join(stage, name))
for sub in ("archive",):
    src = os.path.join(T3, sub)
    for dp, _, fs in os.walk(src):
        rel = os.path.relpath(dp, src)
        dst = os.path.join(stage, sub, rel) if rel != "." else os.path.join(stage, sub)
        os.makedirs(dst, exist_ok=True)
        for f in fs:
            shutil.copy2(os.path.join(dp, f), os.path.join(dst, f))
for f in ("check-import-order.py", "land-check.sh"):
    shutil.copy2(os.path.join(T2, "archive/gor/tools", f), os.path.join(stage, "archive/gor/tools", f))
man = json.load(open(os.path.join(T3, "MANIFEST.json"), encoding="utf-8"))
overlay = 0
for row in man["files"]:
    p = os.path.join(stage, row["path"])
    if not os.path.isfile(p):
        print("OVERLAY_MISSING %s" % row["path"]); findings += 1; continue
    b = open(p, "rb").read()
    if len(b) != row["bytes"] or hashlib.sha256(b).hexdigest() != row["sha256"]:
        print("OVERLAY_MISMATCH %s" % row["path"]); findings += 1; continue
    overlay += 1
print("OVERLAY files=%d/%d" % (overlay, len(man["files"])))
if overlay != len(man["files"]):
    findings += 1
TOOL = os.path.join(stage, "archive/gor/tools/check-import-order.py")
PER = re.compile(r'^IMPORTS_ORDER_(?:OK|FAIL) \d+/(\d+) ')
p = subprocess.run([sys.executable, TOOL], capture_output=True, text=True)
lines = [l for l in (p.stdout + p.stderr).splitlines() if l.strip()]
last = lines[-1] if lines else ""
files = sum(int(m.group(1)) for l in lines for m in [PER.match(l)] if m)
for l in lines:
    if l.startswith("IMPORTS_ORDER_"):
        print(l)
print("DEFAULT rc=%d %s files=%d" % (p.returncode, last, files))
if p.returncode != 0 or last != "IMPORT_ORDER PASS findings=0 roots=1":
    print("DEFAULT_LINE %s" % last); findings += 1
if files != 388:
    print("DEFAULT_FILES %d" % files); findings += 1
flat = os.path.join(stage, "archive/gor/tools/check-import-order-flat.py")
shutil.copy2(os.path.join(T1, "archive/gor/tools/check-import-order.py"), flat)
fp = subprocess.run([sys.executable, flat, "--all"], capture_output=True, text=True)
flat_dups = len([l for l in (fp.stdout + fp.stderr).splitlines() if l.startswith("duplicate import ")])
branch_dups = len([l for l in lines if l.startswith("duplicate import ")])
print("FLAT %d BRANCH %d" % (flat_dups, branch_dups))
if flat_dups != 3:
    print("FLAT_COUNT %d" % flat_dups); findings += 1
if branch_dups != 0:
    print("BRANCH_COUNT %d" % branch_dups); findings += 1
land = open(os.path.join(stage, "archive/gor/tools/land-check.sh"), encoding="utf-8").read().splitlines()
runs = [l for l in land if l.startswith("run ")]
names = [l.split()[1] for l in runs]
step = names.index("import_order") + 1 if "import_order" in names else 0
args = ""
for l in runs:
    if l.split()[1] == "import_order":
        rest = l.split("#")[0].split()
        args = " ".join(rest[4:]) if len(rest) > 4 else ""
print("LAND_CHECK steps=%d import_order=%d args=%s" % (len(runs), step, args or "none"))
if len(runs) != 7:
    print("LAND_STEPS %d" % len(runs)); findings += 1
if step != 2:
    print("LAND_ORDER %d" % step); findings += 1
if args:
    print("LAND_ARGS %s" % args); findings += 1
shutil.rmtree(stage, ignore_errors=True)
dm = re.search(r'findings=(\d+)', last)
dr = re.search(r'roots=(\d+)', last)
print("GATE_%s files=%d findings=%s roots=%s step=%d/7 overlay=%d flat=%d branch=%d"
      % ("OK" if findings == 0 else "FAIL", files, dm.group(1) if dm else "?", dr.group(1) if dr else "?",
         step, overlay, flat_dups, branch_dups))
sys.exit(0 if findings == 0 else 1)
