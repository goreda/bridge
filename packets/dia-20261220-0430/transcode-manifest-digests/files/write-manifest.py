import hashlib, os, sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(root, "FILES.tsv")
rows = []
for dirpath, dirnames, filenames in os.walk(root):
    dirnames.sort()
    for f in sorted(filenames):
        p = os.path.join(dirpath, f)
        rel = os.path.relpath(p, root)
        if rel == "FILES.tsv" or rel.startswith("tools/"):
            continue          # the manifest does not list itself, and tooling is not product bytes
        b = open(p, "rb").read()
        rows.append((rel, len(b), hashlib.sha256(b).hexdigest(),
                     hashlib.sha1(b"blob %d\0" % len(b) + b).hexdigest()))
rows.sort()
with open(out, "w", encoding="utf-8") as fh:
    fh.write("path\tbytes\tsha256\tgit_blob\n")
    for rel, n, sha, blob in rows:
        fh.write(f"{rel}\t{n}\t{sha}\t{blob}\n")
print(f"WROTE {out} {len(rows)} row(s)")
