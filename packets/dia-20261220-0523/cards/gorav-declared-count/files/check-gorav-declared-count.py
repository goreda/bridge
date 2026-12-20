import re, sys
from pathlib import Path
root = Path(sys.argv[1])
ms = (root / "MAIN-SHA.txt")
if not ms.is_file():
    print("SCOPE_FAIL MAIN-SHA.txt is missing"); sys.exit(2)
text = ms.read_text(encoding="utf-8", errors="replace")
m = re.search(r"^(\s*Sources/GorAVPlaybackCore\s+)(\d+) files\s*$", text, re.M)
if not m:
    print("SCOPE_FAIL no declared count for GorAVPlaybackCore"); sys.exit(2)
declared = int(m.group(2))
measured = sum(1 for p in (root / "Sources/GorAVPlaybackCore").rglob("*") if p.is_file())
mods = re.findall(r"^\s*Sources/(\w+)\s+(\d+) files", text, re.M)
total = re.search(r"^\s*(\d+) files in total\.\s*$", text, re.M)
if not total or not mods:
    print("SCOPE_FAIL the module table or the total is missing"); sys.exit(2)
ok = declared == measured and sum(int(n) for _, n in mods) == int(total.group(1))
print("declared %d, measured %d, modules sum %d, total %s" % (declared, measured, sum(int(n) for _, n in mods), total.group(1)))
print("COUNTS_%s %d = %d, total %s" % ("OK" if ok else "FAIL", declared, measured, total.group(1)))
sys.exit(0 if ok else 1)
