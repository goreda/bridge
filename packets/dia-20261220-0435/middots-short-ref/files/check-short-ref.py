import os, re, sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
p = os.path.join(root, "MAIN-SHA.txt")
if not os.path.isfile(p):
    print("SCOPE FAIL: MAIN-SHA.txt is not there")
    sys.exit(1)
txt = open(p, encoding="utf-8").read()
cap = re.search(r"at capture:\s*([0-9a-f]{40})", txt)
short = re.search(r"^short:\s*(\S+)", txt, re.M)
print(f"SCOPE fields capture={bool(cap)} short={bool(short)} in MAIN-SHA.txt")
print("SCOPE method the short field compared to the first len(short) characters of the capture ref")
bad = 0
if not cap:
    print("capture ref absent")
    bad += 1
if not short:
    print("short field absent")
    bad += 1
if cap and short:
    s = short.group(1)
    if cap.group(1).startswith(s):
        print(f"OK short {s} is the prefix of {cap.group(1)}")
    else:
        print(f"short mismatch {s} vs capture {cap.group(1)}")
        bad += 1
print(f"{'SHORT_OK' if bad == 0 else 'SHORT_FAIL'}")
sys.exit(0 if bad == 0 else 1)
