import csv, os, re, sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
main_sha = os.path.join(root, "MAIN-SHA.txt")
if not os.path.isfile(main_sha):
    print("SCOPE FAIL: MAIN-SHA.txt is missing, so the counts it claims cannot be read")
    sys.exit(2)
txt = open(main_sha, encoding="utf-8", errors="replace").read()

# the per-module claims, and the one total the card requires
claims = [(m.group(1), int(m.group(2))) for m in re.finditer(r"Sources/(\w+)\s+(\d+) files", txt)]
if not claims:
    print("SCOPE FAIL: no per-module counts found in MAIN-SHA.txt")
    sys.exit(2)
mods = [c[0] for c in claims]
if len(set(mods)) != len(mods):
    dup = sorted({m for m in mods if mods.count(m) > 1})
    print("SCOPE FAIL: MAIN-SHA.txt counts a module twice: %s" % ", ".join(dup))
    sys.exit(2)
totals = re.findall(r"(\d+) files in total", txt)
if len(totals) != 1:
    print("SCOPE FAIL: MAIN-SHA.txt states %d totals, and this card requires exactly one" % len(totals))
    sys.exit(2)
want_total = int(totals[0])
print("SCOPE %d module lines, no repeats, one total claim (%d)" % (len(claims), want_total))

# the inventory, measured independently of MAIN-SHA.txt
src = os.path.join(root, "Sources")
if not os.path.isdir(src):
    print("SCOPE FAIL: Sources/ is missing")
    sys.exit(2)
all_files = [os.path.join(d, f) for d, _, fs in os.walk(src) for f in fs]
if not all_files:
    print("SCOPE FAIL: Sources/ holds no file, so every count would be vacuous")
    sys.exit(2)
fts = os.path.join(root, "FILES.tsv")
if os.path.isfile(fts):
    listed = sum(1 for r in csv.DictReader(open(fts, encoding="utf-8"), delimiter="\t")
                 if r.get("path", "").startswith("Sources/"))
    if listed != len(all_files):
        print("SCOPE FAIL: FILES.tsv lists %d Sources paths, the disk holds %d" % (listed, len(all_files)))
        sys.exit(2)
    print("SCOPE FILES.tsv agrees with the disk on %d Sources paths" % listed)

ok = bad = 0
total = 0
for mod, want in sorted(claims):
    d = os.path.join(src, mod)
    got = sum(len(fs) for _, _, fs in os.walk(d)) if os.path.isdir(d) else 0
    total += got
    if got == want:
        ok += 1
        print("OK %s %d" % (mod, got))
    else:
        print("count mismatch %s %d != %d" % (mod, got, want))
        bad += 1

if total != want_total:
    print("total mismatch %d != %d" % (total, want_total))
    bad += 1
else:
    print("TOTAL %d files, claimed %d" % (total, want_total))

print("WRAPPER unmeasured: the snapshot wrapper itself was not run here; what is measured is the tree against "
      "MAIN-SHA.txt's five module counts and its one total")
print("%s %d/%d modules, %d files total" % ("COUNTS_OK" if bad == 0 else "COUNTS_FAIL", ok, len(claims), total))
sys.exit(0 if bad == 0 else 1)
