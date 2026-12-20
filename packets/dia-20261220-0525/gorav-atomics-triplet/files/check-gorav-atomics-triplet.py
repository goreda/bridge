import sys
from pathlib import Path
root = Path(sys.argv[1]) / "Sources" / "GorAVCAtomics"
if not root.is_dir():
    print("SCOPE_FAIL %s is not a directory" % root); sys.exit(2)
want = ["gorav_atomics.c", "gorav_atomics.h", "module.modulemap"]
have = {p.name for p in root.iterdir() if p.is_file()}
bad = 0
for w in want:
    if w in have:
        print("present Sources/GorAVCAtomics/%s" % w)
    else:
        print("missing Sources/GorAVCAtomics/%s" % w); bad += 1
print("TRIPLET_%s %d/%d" % ("OK" if bad == 0 else "FAIL", len(want) - bad, len(want)))
sys.exit(0 if bad == 0 else 1)
