import json, sys, os
set_ = json.load(open(sys.argv[1]))
pair_path = sys.argv[2]
ids = {g["id"] for g in set_["glyphs"]}
if not os.path.exists(pair_path):
    print("identity_chain NOT_RUN sidecar-absent"); sys.exit(0)
pair = json.load(open(pair_path))
sc = pair.get("sidecar", {})
ok2 = sc.get("glyphs") == len(set_["glyphs"]) and sc.get("hash") == "synthetic-sidecar-v1"
ok5 = pair.get("glyph") in ids
print("identity_chain I2 %s" % ("PASS" if ok2 else "FAIL"))
print("identity_chain I5 %s" % ("PASS" if ok5 else "FAIL"))
sys.exit(0 if (ok2 and ok5) else 1)
