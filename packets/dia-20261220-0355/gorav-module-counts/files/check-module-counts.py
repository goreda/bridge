import csv, os, re, sys

root = sys.argv[1] if len(sys.argv) > 1 else "."

def die(code, line):
    print(line)
    sys.exit(code)

main_sha = os.path.join(root, "MAIN-SHA.txt")
if not os.path.isfile(main_sha):
    die(2, "SCOPE FAIL: MAIN-SHA.txt is missing, so the counts it claims cannot be read")
txt = open(main_sha, encoding="utf-8", errors="replace").read()

claims = [(m.group(1), int(m.group(2))) for m in re.finditer(r"^\s*Sources/(\w+)\s+(\d+) files", txt, re.M)]
if not claims:
    die(2, "SCOPE FAIL: no per-module counts found in MAIN-SHA.txt")
mods = [c[0] for c in claims]
if len(set(mods)) != len(mods):
    dup = sorted({m for m in mods if mods.count(m) > 1})
    die(2, "SCOPE FAIL: MAIN-SHA.txt counts a module twice: %s" % ", ".join(dup))
totals = re.findall(r"(\d+) files in total", txt)
if len(totals) != 1:
    die(2, "SCOPE FAIL: MAIN-SHA.txt states %d totals, and this card requires exactly one" % len(totals))
want_total = int(totals[0])
print("SCOPE %d module lines, no repeats, one total claim (%d)" % (len(claims), want_total))

# FILES.tsv is required, and the comparison is a set of paths, not a count
fts = os.path.join(root, "FILES.tsv")
if not os.path.isfile(fts):
    die(2, "SCOPE FAIL: FILES.tsv is missing, so the expected inventory is unknown and the scope cannot be proven")
listed = {r["path"] for r in csv.DictReader(open(fts, encoding="utf-8"), delimiter="\t")
          if r.get("path", "").startswith("Sources/")}

src = os.path.join(root, "Sources")
if not os.path.isdir(src):
    die(2, "SCOPE FAIL: Sources/ is missing")
walk_errors = []
all_files = []
for d, _, fs in os.walk(src, onerror=lambda e: walk_errors.append(e)):
    for f in fs:
        all_files.append(os.path.join(d, f))
if walk_errors:
    die(2, "SCOPE FAIL: %d directory/directories could not be read, first %s"
           % (len(walk_errors), getattr(walk_errors[0], "filename", "?")))
if not all_files:
    die(2, "SCOPE FAIL: Sources/ holds no file, so every count would be vacuous")

on_disk = {os.path.relpath(p, root) for p in all_files}
if listed != on_disk:
    missing = sorted(listed - on_disk)
    extra = sorted(on_disk - listed)
    die(2, "SCOPE FAIL: FILES.tsv and the disk disagree on Sources: %d missing (first %s), %d extra (first %s)"
           % (len(missing), missing[0] if missing else "-", len(extra), extra[0] if extra else "-"))
print("SCOPE FILES.tsv equals the disk as a path set, %d Sources paths" % len(on_disk))

ok = bad = 0
for mod, want in sorted(claims):
    d = os.path.join(src, mod)
    got = sum(len(fs) for _, _, fs in os.walk(d)) if os.path.isdir(d) else 0
    if got == want:
        ok += 1
        print("OK %s %d" % (mod, got))
    else:
        print("count mismatch %s %d != %d" % (mod, got, want))
        bad += 1

# the total comes from the inventory on disk, not from the module list
total = len(on_disk)
if total != want_total:
    print("total mismatch %d != %d" % (total, want_total))
    bad += 1
else:
    print("TOTAL %d files, claimed %d" % (total, want_total))

print("WRAPPER unmeasured: the snapshot wrapper itself was not run here; what is measured is the tree against "
      "MAIN-SHA.txt's five module counts and its one total")
print("%s %d/%d modules, %d files total" % ("COUNTS_OK" if bad == 0 else "COUNTS_FAIL", ok, len(claims), total))
sys.exit(0 if bad == 0 else 1)
