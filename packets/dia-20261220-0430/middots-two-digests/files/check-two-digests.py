import csv, hashlib, os, sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
rows = list(csv.DictReader(open(os.path.join(root, "FILES.tsv"), encoding="utf-8"), delimiter="\t"))
print(f"SCOPE rows {len(rows)} from FILES.tsv, columns {', '.join(sorted(rows[0].keys()))}")
print("SCOPE method sha256 over the bytes, and the git blob sha1 recomputed from the same bytes; "
      "the claim is that both digests in the row describe the file the row names")
ok = bad = 0
for r in rows:
    p = os.path.join(root, r["path"])
    if not os.path.isfile(p):
        print(f"missing {r['path']}")
        bad += 1
        continue
    b = open(p, "rb").read()
    good = True
    if hashlib.sha256(b).hexdigest() != r["content_sha256"]:
        print(f"content_sha256 mismatch {r['path']}")
        good = False
    blob = hashlib.sha1(b"blob %d\0" % len(b) + b).hexdigest()
    if blob != r["git_blob"]:
        print(f"git_blob mismatch {r['path']} manifest={r['git_blob']} computed={blob}")
        good = False
    ok += good
    bad += not good
print(f"{'DIGESTS_OK' if bad == 0 else 'DIGESTS_FAIL'} {ok}/{len(rows)}")
sys.exit(0 if bad == 0 else 1)
