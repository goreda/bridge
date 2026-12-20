import csv, os, re, sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
here = os.path.dirname(os.path.abspath(__file__))
table = sys.argv[2] if len(sys.argv) > 2 else os.path.join(here, "ABSENCES.tsv")

def die(code, line):
    print(line)
    sys.exit(code)

# 1. the scope has to exist before an absence can be claimed inside it
main_sha = os.path.join(root, "MAIN-SHA.txt")
if not os.path.isfile(main_sha):
    die(2, "SCOPE FAIL: MAIN-SHA.txt is missing, so the ref the absence is claimed at cannot be read")
txt = open(main_sha, encoding="utf-8", errors="replace").read()
ref = re.search(r"\b([0-9a-f]{40})\b", txt)
if not ref:
    die(2, "SCOPE FAIL: MAIN-SHA.txt names no 40-hex capture ref, so the absence has no revision to hold at")
print("SCOPE ref %s" % ref.group(1))

src = os.path.join(root, "Sources")
if not os.path.isdir(src):
    die(2, "SCOPE FAIL: Sources/ is missing, so there is no inventory to search")
all_files = [os.path.join(d, f) for d, _, fs in os.walk(src) for f in fs]
files = [p for p in all_files if p.endswith(".swift")]
if not files:
    die(2, "SCOPE FAIL: Sources/ holds no .swift file, so a clean result would be vacuous")
unreadable = [p for p in files if not os.access(p, os.R_OK)]
if unreadable:
    die(2, "SCOPE FAIL: %d .swift file(s) unreadable, first %s" % (len(unreadable), os.path.relpath(unreadable[0], root)))
print("SCOPE inventory %d .swift files under Sources, all readable" % len(files))

# the FILES.tsv inventory has to agree with what is on disk, or the scope is not the snapshot's
fts = os.path.join(root, "FILES.tsv")
if os.path.isfile(fts):
    listed = set()
    for r in csv.DictReader(open(fts, encoding="utf-8"), delimiter="\t"):
        p = r.get("path", "")
        if p.startswith("Sources/"):
            listed.add(p)
    on_disk = {os.path.relpath(p, root) for p in all_files}
    if listed != on_disk:
        missing = sorted(listed - on_disk)[:2]
        extra = sorted(on_disk - listed)[:2]
        die(2, "SCOPE FAIL: FILES.tsv and the disk disagree on Sources (%d listed, %d on disk; missing %s; extra %s)"
               % (len(listed), len(on_disk), missing, extra))
    print("SCOPE FILES.tsv agrees with the disk on all %d Sources paths" % len(listed))

# 2. the list itself has to be complete, non-empty and duplicate free
rows = list(csv.DictReader(open(table, encoding="utf-8"), delimiter="\t"))
if not rows:
    die(3, "LIST FAIL: ABSENCES.tsv has no rows, so there is nothing to prove absent")
idents = [r.get("identifier", "") for r in rows]
if any(not i.strip() for i in idents):
    die(3, "LIST FAIL: ABSENCES.tsv has an empty identifier")
if len(set(idents)) != len(idents):
    dup = sorted({i for i in idents if idents.count(i) > 1})
    die(3, "LIST FAIL: ABSENCES.tsv repeats %s" % ", ".join(dup))
short = [r["identifier"] for r in rows if len(r.get("note", "").strip()) < 20]
if short:
    die(3, "LIST FAIL: no reason recorded for %s" % ", ".join(short))
print("LIST %d identifiers, no repeats, each with a reason" % len(idents))

# 3. the search is literal text, and says so
print("SCOPE literal text search over Sources/**/*.swift; this is not declaration analysis")

ok = bad = 0
for ident in idents:
    hits = []
    for p in files:
        body = open(p, encoding="utf-8", errors="replace").read()
        if ident in body:
            hits.append(os.path.relpath(p, root))
    if hits:
        print("present %s in %s" % (ident, hits[0]))
        bad += 1
    else:
        ok += 1
        print("OK absent %s" % ident)

print("WRAPPER unmeasured: the snapshot wrapper itself was not run here; what is measured is the snapshot tree "
      "against the identifiers this card names, by literal text search")
print("%s %d/%d" % ("ABSENT_OK" if bad == 0 else "ABSENT_FAIL", ok, len(idents)))
sys.exit(0 if bad == 0 else 1)
