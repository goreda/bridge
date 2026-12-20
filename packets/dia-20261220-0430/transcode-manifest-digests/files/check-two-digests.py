import csv, hashlib, os, sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
rows = list(csv.DictReader(open(os.path.join(root, "FILES.tsv"), encoding="utf-8"), delimiter="\t"))
cols = set(rows[0].keys())
sha_key = "content_sha256" if "content_sha256" in cols else "sha256"
blob_key = "git_blob" if "git_blob" in cols else "git_blob_sha1"
if sha_key not in cols or blob_key not in cols:
    print(f"SCOPE FAIL: FILES.tsv carries no digest pair (columns {', '.join(sorted(cols))})")
    sys.exit(1)
print(f"SCOPE rows {len(rows)} from FILES.tsv, digest columns {sha_key} and {blob_key}")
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
    if hashlib.sha256(b).hexdigest() != r[sha_key]:
        print(f"{sha_key} mismatch {r['path']}")
        good = False
    blob = hashlib.sha1(b"blob %d\0" % len(b) + b).hexdigest()
    if blob != r[blob_key]:
        print(f"{blob_key} mismatch {r['path']} manifest={r[blob_key]} computed={blob}")
        good = False
    ok += good
    bad += not good
print(f"{'DIGESTS_OK' if bad == 0 else 'DIGESTS_FAIL'} {ok}/{len(rows)}")
sys.exit(0 if bad == 0 else 1)
