import os, re, sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
txt = open(os.path.join(root, "MAIN-SHA.txt"), encoding="utf-8").read()
claimed = {m.group(1): int(m.group(2)) for m in re.finditer(r"Sources/(\w+)\s+(\d+) files", txt)}
total_claim = re.search(r"(\d+) files in total", txt)
if not claimed:
    print("no per-module counts found in MAIN-SHA.txt")
    sys.exit(1)
ok = bad = 0
total = 0
for mod, want in sorted(claimed.items()):
    d = os.path.join(root, "Sources", mod)
    got = sum(len(fs) for _, _, fs in os.walk(d)) if os.path.isdir(d) else 0
    total += got
    if got == want:
        ok += 1
        print(f"OK {mod} {got}")
    else:
        print(f"count mismatch {mod} {got} != {want}")
        bad += 1
if total_claim:
    want_total = int(total_claim.group(1))
    if total != want_total:
        print(f"total mismatch {total} != {want_total}")
        bad += 1
    else:
        print(f"OK total {total}")
print(f"{'COUNTS_OK' if bad == 0 else 'COUNTS_FAIL'} {ok}/{len(claimed)} modules, {total} files total")
sys.exit(0 if bad == 0 else 1)
