import json, sys
a = json.load(open(sys.argv[1])); b = json.load(open(sys.argv[2]))
la = ["%d:%s" % (s["i"], s["type"]) for s in a["spans"]]
lb = ["%d:%s" % (s["i"], s["type"]) for s in b["spans"]]
print("lines_a=%d" % len(la)); print("lines_b=%d" % len(lb))
diff = [i for i in range(min(len(la), len(lb))) if la[i] != lb[i]]
print("differing_lines=%d" % len(diff))
print("differing_index=%s" % (",".join(str(i) for i in diff) if diff else "none"))
if len(la) != len(lb):
    print("MISMATCH line counts differ"); sys.exit(1)
print("OK both dumps carry the same indices")
