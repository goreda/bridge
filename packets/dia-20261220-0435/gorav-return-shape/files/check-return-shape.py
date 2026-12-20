import os, re, sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
target = os.path.join(root, "Sources/GorAVPlaybackCore/PlaybackCore.swift")
claims = [("replaceVideoSource", 823), ("commitFrame", 468)]
if not os.path.isfile(target):
    print(f"SCOPE FAIL: {target} is not there")
    sys.exit(1)
lines = open(target, encoding="utf-8", errors="replace").read().split("\n")
print(f"SCOPE file Sources/GorAVPlaybackCore/PlaybackCore.swift, {len(claims)} declarations named by MAIN-SHA.txt")
print("SCOPE method the declaration is joined from its named line until the return arrow; the claim is "
      "that the declared return type is the bare Bool MAIN-SHA.txt says it is, not an outcome type")
ok = bad = 0
for name, ln in claims:
    if ln - 1 >= len(lines) or name not in lines[ln - 1]:
        print(f"declaration not at {ln}: {name}")
        bad += 1
        continue
    sig = ""
    for l in lines[ln - 1:ln + 12]:
        sig += " " + l.strip()
        if "->" in sig or "{" in sig:
            break
    m = re.search(r"->\s*([A-Za-z_][A-Za-z0-9_]*)", sig)
    ret = m.group(1) if m else "(none)"
    if ret == "Bool":
        ok += 1
        print(f"OK {name} -> Bool")
    else:
        print(f"return shape {name} -> {ret}")
        bad += 1
print(f"{'SHAPE_OK' if bad == 0 else 'SHAPE_FAIL'} {ok}/{len(claims)}")
sys.exit(0 if bad == 0 else 1)
