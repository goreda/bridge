import csv, os, re, sys

# The revision this card's absence claim is made at: MAIN-SHA.txt's own named field must say this, and the
# field must be a full 40-hex sha, before anything is claimed absent at it.
EXPECTED_REF = "4b651d8d8ff6ae24b576a7ca4522f1fafb867bce"

root = sys.argv[1] if len(sys.argv) > 1 else "."
here = os.path.dirname(os.path.abspath(__file__))
table = sys.argv[2] if len(sys.argv) > 2 else os.path.join(here, "ABSENCES.tsv")

def die(code, line):
    print(line)
    sys.exit(code)

# 1. the named ref field, bound to the expected revision
main_sha = os.path.join(root, "MAIN-SHA.txt")
if not os.path.isfile(main_sha):
    die(2, "SCOPE FAIL: MAIN-SHA.txt is missing, so the ref the absence is claimed at cannot be read")
txt = open(main_sha, encoding="utf-8", errors="replace").read()
named = re.search(r"^gorav main at capture:\s*([0-9a-f]{40})\s*$", txt, re.M)
check = re.search(r"^ref check:.*->\s*([0-9a-f]{40})\s*$", txt, re.M)
if not named:
    die(2, "SCOPE FAIL: MAIN-SHA.txt has no 'gorav main at capture:' field with a full 40-hex sha")
if not check:
    die(2, "SCOPE FAIL: MAIN-SHA.txt has no 'ref check:' field with a full 40-hex sha")
if named.group(1) != check.group(1):
    die(2, "SCOPE FAIL: MAIN-SHA.txt's two ref fields disagree: capture %s, ref check %s" % (named.group(1), check.group(1)))
if named.group(1) != EXPECTED_REF:
    die(2, "SCOPE FAIL: this card's absence is claimed at %s, the snapshot names %s" % (EXPECTED_REF, named.group(1)))
print("SCOPE ref %s, named in MAIN-SHA.txt and equal to the card's expected revision" % named.group(1))

# 2. the inventory: FILES.tsv is required, and it has to agree with the disk as a set of paths
fts = os.path.join(root, "FILES.tsv")
if not os.path.isfile(fts):
    die(2, "SCOPE FAIL: FILES.tsv is missing, so the expected inventory is unknown and the scope cannot be proven")
src = os.path.join(root, "Sources")
if not os.path.isdir(src):
    die(2, "SCOPE FAIL: Sources/ is missing, so there is no inventory to search")

walk_errors = []
def onerror(e):
    walk_errors.append(e)

all_files = []
for d, _, fs in os.walk(src, onerror=onerror):
    for f in fs:
        all_files.append(os.path.join(d, f))
if walk_errors:
    first = walk_errors[0]
    die(2, "SCOPE FAIL: %d directory/directories could not be read, first %s" % (len(walk_errors), getattr(first, "filename", "?")))
if not all_files:
    die(2, "SCOPE FAIL: Sources/ holds no file, so a clean result would be vacuous")

listed = {r["path"] for r in csv.DictReader(open(fts, encoding="utf-8"), delimiter="\t")
          if r.get("path", "").startswith("Sources/")}
on_disk = {os.path.relpath(p, root) for p in all_files}
if listed != on_disk:
    missing = sorted(listed - on_disk)
    extra = sorted(on_disk - listed)
    die(2, "SCOPE FAIL: FILES.tsv and the disk disagree on Sources: %d missing (first %s), %d extra (first %s)"
           % (len(missing), missing[0] if missing else "-", len(extra), extra[0] if extra else "-"))
print("SCOPE inventory %d files under Sources, all readable, equal to FILES.tsv as a path set" % len(on_disk))

files = [p for p in all_files if p.endswith(".swift")]
if not files:
    die(2, "SCOPE FAIL: Sources/ holds no .swift file, so a text search over it proves nothing")
unreadable = [p for p in files if not os.access(p, os.R_OK)]
if unreadable:
    die(2, "SCOPE FAIL: %d .swift file(s) unreadable, first %s" % (len(unreadable), os.path.relpath(unreadable[0], root)))

# 3. the list itself
if not os.path.isfile(table):
    die(3, "LIST FAIL: %s is missing" % table)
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
      "against the identifiers this card names, by literal text search at the named revision")
print("%s %d/%d" % ("ABSENT_OK" if bad == 0 else "ABSENT_FAIL", ok, len(idents)))
sys.exit(0 if bad == 0 else 1)
