import csv, hashlib, os, sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
rows = list(csv.DictReader(open(os.path.join(root, "FILES.tsv"), encoding="utf-8"), delimiter="\t"))
if not rows:
    print("SCOPE FAIL: FILES.tsv has no rows")
    sys.exit(1)
print(f"SCOPE rows {len(rows)} from FILES.tsv, columns {', '.join(sorted(rows[0].keys()))}")
print("SCOPE method sha256 over the bytes, and the git blob sha1 recomputed from the same bytes "
      "(sha1(\"blob <len>\\0\" + bytes)); no repository is read")
ok = bad = 0
for r in rows:
    p = os.path.join(root, r["path"])
    if not os.path.isfile(p):
        print(f"missing {r['path']}")
        bad += 1
        continue
    b = open(p, "rb").read()
    sha = hashlib.sha256(b).hexdigest()
    blob = hashlib.sha1(b"blob %d\0" % len(b) + b).hexdigest()
    good = True
    if sha != r["sha256"]:
        print(f"sha256 mismatch {r['path']}")
        good = False
    if blob != r["git_blob_sha1"]:
        print(f"blob mismatch {r['path']} manifest={r['git_blob_sha1']} computed={blob}")
        good = False
    ok += good
    bad += not good
print(f"{'DIGESTS_OK' if bad == 0 else 'DIGESTS_FAIL'} {ok}/{len(rows)}")
sys.exit(0 if bad == 0 else 1)
