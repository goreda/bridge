import sys
from pathlib import Path
root = Path(sys.argv[1])
hdr = root / "Sources/GorAVCAtomics/gorav_atomics.h"
core = root / "Sources/GorAVCore"
if not hdr.is_file():
    print("SCOPE_FAIL the header is missing"); sys.exit(2)
text = hdr.read_text(encoding="utf-8", errors="replace")
declared = [n for n in ("gorav_acell_create", "gorav_acell_destroy") if n in text]
calls = sum(1 for f in core.rglob("*.swift")
            for l in f.read_text(encoding="utf-8", errors="replace").splitlines() if "gorav_acell_create(" in l)
ok = len(declared) == 2 and calls == 2
print("declared %d/2, call sites %d" % (len(declared), calls))
print("EXPORT_%s %d symbols, %d call sites" % ("OK" if ok else "FAIL", len(declared), calls))
sys.exit(0 if ok else 1)
