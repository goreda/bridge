import re, sys
from pathlib import Path
root = Path(sys.argv[1]) / "Sources/GorAVPlaybackCore"
if not root.is_dir():
    print("SCOPE_FAIL no GorAVPlaybackCore"); sys.exit(2)
want = {"LabCropEngine.swift": 32768, "LabVobSubDecoder.swift": 4096, "LabPGSDecoder.swift": 4096}
vals = {}
for f, expect in want.items():
    p = root / f
    if not p.is_file():
        print("SCOPE_FAIL %s is missing" % f); sys.exit(2)
    m = re.search(r"static let maxDim\s*=\s*(\d+)", p.read_text(encoding="utf-8", errors="replace"))
    if not m:
        print("SCOPE_FAIL no maxDim in %s" % f); sys.exit(2)
    vals[f] = int(m.group(1))
distinct = sorted(set(vals.values()))
ok = vals == want and len(distinct) > 1
print("maxDim " + ", ".join("%s=%d" % (f, v) for f, v in sorted(vals.items())))
if len(distinct) == 1:
    print("MAXDIM_CONSISTENT %d" % distinct[0])
elif ok:
    print("MAXDIM_INCONSISTENT %s" % " vs ".join(str(v) for v in distinct))
else:
    print("MAXDIM_OTHER_SET %s (expected 4096 vs 32768)" % ", ".join("%s=%d" % (f, v) for f, v in sorted(vals.items())))
sys.exit(0 if ok else 1)
