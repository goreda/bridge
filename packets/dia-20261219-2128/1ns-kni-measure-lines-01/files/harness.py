import json, sys
cap = json.load(open(sys.argv[1]))
lines = cap.get("lines", [])
if not lines:
    print("KN_T_LINE_PX=none"); print("KN_CAPTURE_DUMP=count=0"); sys.exit(1)
mx = max(l.get("px", 0) for l in lines)
print("KN_T_LINE_PX=%d" % mx)
print("KN_CAPTURE_DUMP=count=%d" % len(lines))
