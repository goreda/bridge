import hashlib, re, sys
from pathlib import Path
root = Path(sys.argv[1])
ms = root / "MAIN-SHA.txt"
f = root / "Sources/GorAVPlaybackCore/PlaybackCore.swift"
for p in (ms, f):
    if not p.is_file():
        print("SCOPE_FAIL %s is missing" % p.name); sys.exit(2)
text = ms.read_text(encoding="utf-8", errors="replace")
m = re.search(r"PlaybackCore\.swift\s+blob ([0-9a-f]{40}),\s*\n\s*([\d,]+) B,\s*([\d,]+) lines", text)
if not m:
    print("SCOPE_FAIL MAIN-SHA carries no PlaybackCore blob field"); sys.exit(2)
blob, size, lines = m.group(1), int(m.group(2).replace(",", "")), int(m.group(3).replace(",", ""))
data = f.read_bytes()
got = hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()
ok = got == blob and len(data) == size and data.count(b"\n") == lines
print("blob %s, %d B, %d lines" % (got[:8], len(data), data.count(b"\n")))
print("BLOB_%s %s %d B %d lines" % ("OK" if ok else "FAIL", got[:8], len(data), data.count(b"\n")))
sys.exit(0 if ok else 1)
