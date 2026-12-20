import sys
from pathlib import Path
root = Path(sys.argv[1]) / "Sources"
if not root.is_dir():
    print("SCOPE_FAIL no Sources directory"); sys.exit(2)
want = ["GorAVCAtomics", "GorAVCore", "GorAVNativeProbeKit", "GorAVPlaybackCore", "GorAVSubtitles"]
missing = [w for w in want if not (root / w).is_dir()]
if missing:
    print("SCOPE_FAIL module directory missing: %s" % ", ".join(missing)); sys.exit(2)
empty = [w for w in want if sum(1 for p in (root / w).rglob("*") if p.is_file()) == 0]
for w in empty:
    print("empty module Sources/%s" % w)
print("MODULES_%s %d/%d non-empty" % ("OK" if not empty else "FAIL", len(want) - len(empty), len(want)))
sys.exit(0 if not empty else 1)
