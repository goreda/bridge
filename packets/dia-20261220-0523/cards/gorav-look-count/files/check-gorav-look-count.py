import re, sys
from pathlib import Path
p = Path(sys.argv[1]) / "Sources/GorAVPlaybackCore/LookParameters.swift"
if not p.is_file():
    print("SCOPE_FAIL LookParameters.swift is missing"); sys.exit(2)
text = p.read_text(encoding="utf-8", errors="replace")
m = re.search(r"static let count\s*=\s*(\d+)", text)
if not m:
    print("SCOPE_FAIL no declared count"); sys.exit(2)
declared = int(m.group(1))
entries = sum(1 for l in text.splitlines() if "LookParameter(name:" in l)
ok = declared == entries and entries > 0
print("declared %d, entries %d" % (declared, entries))
print("COUNT_%s %d = %d" % ("OK" if ok else "FAIL", declared, entries))
sys.exit(0 if ok else 1)
