import sys
from pathlib import Path
root = Path(sys.argv[1]) / "Sources"
if not root.is_dir():
    print("SCOPE_FAIL no Sources directory"); sys.exit(2)
mods = sorted(p for p in root.iterdir() if p.is_dir())
if len(mods) != 5:
    print("SCOPE_FAIL expected five module directories, found %d" % len(mods)); sys.exit(2)
bad = 0
for m in mods:
    n = sum(1 for p in m.rglob("*") if p.is_file())
    if n == 0:
        print("empty module Sources/%s" % m.name); bad += 1
    else:
        print("ok Sources/%s %d files" % (m.name, n))
print("MODULES_%s %d/%d" % ("OK" if bad == 0 else "FAIL", len(mods) - bad, len(mods)))
sys.exit(0 if bad == 0 else 1)
