import re, sys
from pathlib import Path
root = Path(sys.argv[1])
EXPORT = re.compile(r"^\s*export\s+(?:async\s+)?(?:function|const|let|var|class)\s+([A-Za-z_$][\w$]*)")
files = sorted(p for p in root.rglob("*") if p.is_file() and p.suffix in (".js", ".mjs"))
if not files:
    print("SCOPE_FAIL no js/mjs files"); sys.exit(2)
owner, dups = {}, []
for f in files:
    for line in f.read_text(encoding="utf-8", errors="replace").splitlines():
        m = EXPORT.match(line)
        if not m:
            continue
        name, rel = m.group(1), str(f.relative_to(root))
        if name in owner and owner[name] != rel:
            dups.append((name, owner[name], rel))
        else:
            owner.setdefault(name, rel)
for name, a, b in dups:
    print("duplicate export %s in %s and %s" % (name, a, b))
print("EXPORTS_%s %d files, %d duplicate name%s" % ("OK" if not dups else "FAIL", len(files), len(dups), "" if len(dups) == 1 else "s"))
sys.exit(0 if not dups else 1)
