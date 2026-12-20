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
affected, findings = set(), []
for f in files:
    seen, declared = {}, False
    for n, line in enumerate(f.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
        if COND.match(line) or line.lstrip().startswith("//"):
            continue
        m = IMPORT.match(line)
        if m:
            mod = m.group(1)
            if mod in seen:
                findings.append("duplicate import %s import %s" % (f.relative_to(root), mod)); affected.add(str(f))
            elif declared:
                findings.append("late import %s import %s line %d" % (f.relative_to(root), mod, n)); affected.add(str(f))
            seen[mod] = n
            continue
        if DECL.match(line):
            declared = True
for line in findings:
    print(line)
clean = len(files) - len(affected)
print("IMPORTS_%s %d/%d files, %d finding%s" % ("OK" if not affected else "FAIL", clean, len(files),
                                                len(findings), "" if len(findings) == 1 else "s"))
sys.exit(0 if not affected else 1)
