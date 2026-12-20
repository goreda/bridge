import csv, hashlib, os, re, sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
rows = list(csv.DictReader(open(os.path.join(root, "FILES.tsv"), encoding="utf-8"), delimiter="\t"))
ok = bad = 0
listed = set()
duplicates = []
for r in rows:
    p = os.path.join(root, r["path"])
    if r["path"] in listed:
        duplicates.append(r["path"])
    listed.add(r["path"])
    if not os.path.isfile(p):
        print(f"missing {r['path']}")
        bad += 1
        continue
    b = open(p, "rb").read()
    if hashlib.sha256(b).hexdigest() == r["sha256"] and len(b) == int(r["bytes"]):
        ok += 1
    else:
        print(f"sha256 mismatch {r['path']}")
        bad += 1
for d in duplicates:
    print(f"duplicate {d}")

# Revision binding: every row's ref must be the ref the capture names, and each row must carry a
# well-formed blob sha1. This is what ties the manifest to the snapshot it claims to describe.
# The capture ref is taken as the whole field first and validated after, so "malformed" is a state
# the checker can actually reach. Matching the sha pattern here would have made that branch dead code:
# a value that failed the pattern would simply read as "no ref", which is a different defect.
declared = ""
ms = os.path.join(root, "MAIN-SHA.txt")
if os.path.isfile(ms):
    m = re.search(r"at capture:[ \t]*(\S*)", open(ms, encoding="utf-8").read())
    declared = (m.group(1) if m else "").strip()
refs = set()
for r in rows:
    ref = (r.get("ref") or "").strip()
    refs.add(ref)
    if not re.fullmatch(r"[0-9a-f]{40}", (r.get("git_blob_sha1") or "").strip()):
        print(f"blob sha malformed {r['path']}")
        bad += 1
    if re.fullmatch(r"[0-9a-f]{40}", declared) and ref != declared:
        print(f"ref mismatch {r['path']} {ref or '(none)'} != {declared}")
        bad += 1
if not declared:
    # No usable capture ref means the revision binding this checker exists for is absent: that is a
    # failure, not a note. A manifest nobody can tie to a ref describes bytes nobody can place.
    print("ref unmeasured: MAIN-SHA.txt names no capture ref")
    bad += 1
elif not re.fullmatch(r"[0-9a-f]{40}", declared):
    print(f"ref malformed {declared}")
    bad += 1
else:
    agreeing = sum(1 for r in rows if (r.get("ref") or "").strip() == declared)
    print(f"REF {declared} rows agreeing {agreeing}/{len(rows)}")
print(f"UNIQUE {len(listed)}/{len(rows)} paths")

# What this checker cannot measure, said out loud instead of assumed.
print("PROVENANCE unmeasured: that these bytes came from the named ref cannot be re-derived "
      "without the repository; measured here is the tree against the manifest, the manifest's "
      "own uniqueness, and its revision binding.")

allowed = {"FILES.tsv", "MAIN-SHA.txt"}
unlisted = []
for dirpath, _, files in os.walk(root):
    for f in files:
        rel = os.path.relpath(os.path.join(dirpath, f), root)
        if rel not in listed and rel not in allowed:
            unlisted.append(rel)
for u in unlisted:
    print(f"unlisted {u}")
passed = bad == 0 and not unlisted and not duplicates
print(f"{'MANIFEST_OK' if passed else 'MANIFEST_FAIL'} {ok}/{len(rows)} listed, {len(unlisted)} unlisted")
sys.exit(0 if passed else 1)
