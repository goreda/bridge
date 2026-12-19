import json, sys
d=json.load(open(sys.argv[1])); idx=[s["i"] for s in d["spans"]]
print("lines=%d order=%s" % (len(idx), ",".join(map(str,idx))))
if idx != sorted(idx):
    print("REFUSED DUMP_ORDER the lines are not in span order"); sys.exit(2)
for a,b in zip(idx, idx[1:]):
    if b != a+1:
        print("REFUSED DUMP_GAP missing index %d" % (a+1)); sys.exit(3)
print("OK the dump follows span order with no gap")
