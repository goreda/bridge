import hashlib, sys
from pathlib import Path
root = Path(sys.argv[1])
fts = root / "FILES.tsv"
if not fts.is_file():
    print("SCOPE_FAIL FILES.tsv is missing"); sys.exit(2)
rows = [l.split("\t") for l in fts.read_text(encoding="utf-8").splitlines() if l.strip()]
hdr, body = rows[0], rows[1:]
if "path" not in hdr:
    print("SCOPE_FAIL no path column"); sys.exit(2)
pi, bi, li, si = hdr.index("path"), hdr.index("git_blob"), hdr.index("lines"), hdr.index("bytes")
bad = 0
for r in body:
    f = root / r[pi]
    if not f.is_file():
        print("missing %s" % r[pi]); bad += 1; continue
    data = f.read_bytes()
    blob = hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()
    lines = data.count(b"\n")
    if blob != r[bi] or str(len(data)) != r[si] or str(lines) != r[li]:
        print("row mismatch %s blob %s/%s bytes %d/%s lines %d/%s" % (r[pi], blob[:8], r[bi][:8], len(data), r[si], lines, r[li]))
        bad += 1
print("ROW_%s %d/%d rows recomputed" % ("OK" if bad == 0 else "FAIL", len(body) - bad, len(body)))
sys.exit(0 if bad == 0 else 1)
