import re, sys
from pathlib import Path
root = Path(sys.argv[1])
DECL = re.compile(r"^(?:@\w+\s+)*(?:public\s+|internal\s+|private\s+|fileprivate\s+|open\s+|final\s+|static\s+|class\s+|override\s+)*"
                  r"(?:func|var|let|struct|class|enum|protocol|extension|typealias|init|subscript|deinit|actor|case)\b")
IMPORT = re.compile(r"^\s*(?:@testable\s+)?import\s+([A-Za-z_][\w.]*)")
COND = re.compile(r"^\s*#(?:if|elseif|else|endif)\b")
files = sorted(root.rglob("*.swift"))
if not files:
    print("SCOPE_FAIL no swift files"); sys.exit(2)
bad, checked = 0, 0
for f in files:
    checked += 1
    seen, declared = {}, False
    for n, line in enumerate(f.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
        if COND.match(line) or line.lstrip().startswith("//"):
            continue
        m = IMPORT.match(line)
        if m:
            mod = m.group(1)
            if mod in seen:
                print("duplicate import %s import %s" % (f.relative_to(root), mod)); bad += 1
            elif declared:
                print("late import %s import %s line %d" % (f.relative_to(root), mod, n)); bad += 1
            seen[mod] = n
            continue
        if DECL.match(line):
            declared = True
print("IMPORTS_%s %d/%d" % ("OK" if bad == 0 else "FAIL", checked - bad, checked))
sys.exit(0 if bad == 0 else 1)
