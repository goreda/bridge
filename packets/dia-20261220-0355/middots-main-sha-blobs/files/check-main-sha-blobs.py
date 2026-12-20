import hashlib, os, re, sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
expect_claims = int(sys.argv[2]) if len(sys.argv) > 2 else 3

ms = os.path.join(root, "MAIN-SHA.txt")
if not os.path.isfile(ms):
    print(f"SCOPE FAIL: {ms} is not there; there is nothing to check")
    sys.exit(1)
txt = open(ms, encoding="utf-8").read()

# The claim list, checked as a list before any value is compared: a parser that finds two of three
# lines and reports BLOBS_OK 2/2 would be a checker agreeing with itself.
claims = re.findall(r"^\s+(\S+)\s+([0-9a-f]{40})\b", txt, re.M)
names = [n for n, _ in claims]
bad = 0
print(f"SCOPE claims {len(claims)} blob sha1 lines parsed from MAIN-SHA.txt, expected {expect_claims}")
if len(claims) != expect_claims:
    print(f"claim count {len(claims)} != {expect_claims}")
    bad += 1
for n in sorted({n for n in names if names.count(n) > 1}):
    print(f"duplicate claim {n}")
    bad += 1

# What was searched and how, said before the answer so the answer cannot be read as more than it is.
total_bytes = 0
for name, _ in claims:
    p = os.path.join(root, name)
    if not os.path.isfile(p):
        print(f"missing {name}")
        bad += 1
        continue
    n = os.path.getsize(p)
    total_bytes += n
    print(f"SCOPE file {name} {n} bytes, readable")
print(f"SCOPE inventory {len(claims)} claimed paths, {total_bytes} bytes read")
print("SCOPE method git blob sha1 computed from the bytes as sha1(\"blob <len>\\0\" + bytes); "
      "no repository is read, so this proves the tree matches the claim, not that the claim's "
      "three-way comparison happened")

ok = 0
for name, claim in claims:
    p = os.path.join(root, name)
    if not os.path.isfile(p):
        continue
    b = open(p, "rb").read()
    got = hashlib.sha1(b"blob %d\0" % len(b) + b).hexdigest()
    if got == claim:
        ok += 1
        print(f"OK {name} {got}")
    else:
        print(f"blob mismatch {name} claim={claim} computed={got}")
        bad += 1
print(f"{'BLOBS_OK' if bad == 0 else 'BLOBS_FAIL'} {ok}/{len(claims)}")
sys.exit(0 if bad == 0 else 1)
