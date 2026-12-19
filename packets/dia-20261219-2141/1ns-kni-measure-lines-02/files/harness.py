import json, sys
d=json.load(open(sys.argv[1])); lines=d.get("lines",[])
if not lines:
    print("KN_T_LINE_PX=none"); print("KN_CAPTURE_DUMP=count=0"); sys.exit(1)
print("KN_T_LINE_PX=%d" % max(l.get("px",0) for l in lines))
print("KN_CAPTURE_DUMP=count=%d" % len(lines))
