import os, re, sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
src = os.path.join(root, "Sources")
modules = sorted(d for d in os.listdir(src) if os.path.isdir(os.path.join(src, d)))
print(f"SCOPE modules {len(modules)} under Sources: {', '.join(modules)}")
print("SCOPE method a line scan for `import <Name>`; only names starting with GorAV are judged, "
      "and the claim is that each names a directory in this closure. Platform modules are out of scope")
files = 0
bad = 0
for d, _, fs in os.walk(src):
    for f in sorted(fs):
        if not f.endswith(".swift"):
            continue
        files += 1
        p = os.path.join(d, f)
        for im in re.findall(r"^\s*import\s+([A-Za-z_][A-Za-z0-9_]*)",
                             open(p, encoding="utf-8", errors="replace").read(), re.M):
            if im.startswith("GorAV") and im not in modules:
                print(f"unknown module {os.path.relpath(p, root)} {im}")
                bad += 1
print(f"SCOPE files {files} swift files scanned")
print(f"{'IMPORTS_OK' if bad == 0 else 'IMPORTS_FAIL'} {files} files, {bad} unknown project module(s)")
sys.exit(0 if bad == 0 else 1)
