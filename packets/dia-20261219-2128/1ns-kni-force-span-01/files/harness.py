import json, sys, os
sp = json.load(open(sys.argv[1]))
force = os.environ.get("KN_FORCE_SPAN", "0") == "1"
base = ["%d:%s" % (s["i"], s["type"]) for s in sp["spans"]]
out = []
for s in sp["spans"]:
    t = s["type"]
    if force and s["i"] == 1:
        t = "forced-curve"
    out.append("%d:%s" % (s["i"], t))
diff = [i for i, (a, b) in enumerate(zip(base, out)) if a != b]
for i, line in enumerate(out):
    print("KN_FIT_DUMP %s" % line)
print("differing_lines=%d" % len(diff))
print("differing_span=%s" % (",".join(str(i) for i in diff) if diff else "none"))
if force and diff != [1]:
    print("MISMATCH force mode changed %d lines, expected exactly 1 at span 1" % len(diff)); sys.exit(1)
if not force and diff:
    print("MISMATCH force off changed %d lines" % len(diff)); sys.exit(1)
print("OK")
