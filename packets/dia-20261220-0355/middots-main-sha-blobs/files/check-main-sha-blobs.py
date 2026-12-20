import hashlib, os, re, sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
txt = open(os.path.join(root, "MAIN-SHA.txt"), encoding="utf-8").read()
# MAIN-SHA.txt states the claim in prose: three blobs, each on its own line as `name  <sha1>`.
claims = re.findall(r"^\s+(\S+)\s+([0-9a-f]{40})\b", txt, re.M)
if not claims:
    print("no blob claims found in MAIN-SHA.txt")
    sys.exit(1)
ok = bad = 0
for name, claim in claims:
    p = os.path.join(root, name)
    if not os.path.isfile(p):
        print(f"missing {name}")
        bad += 1
        continue
    b = open(p, "rb").read()
    got = hashlib.sha1(b"blob %d\0" % len(b) + b).hexdigest()   # git blob sha1, no repository needed
    if got == claim:
        ok += 1
        print(f"OK {name} {got}")
    else:
        print(f"blob mismatch {name} claim={claim} computed={got}")
        bad += 1
print(f"{'BLOBS_OK' if bad == 0 else 'BLOBS_FAIL'} {ok}/{len(claims)}")
sys.exit(0 if bad == 0 else 1)
