import json, sys, os
set_ = json.load(open(sys.argv[1]))
pair_path = sys.argv[2]
ids = {g["id"] for g in set_["glyphs"]}
if not os.path.exists(pair_path):
    # The sidecar is a required input and it is absent, so this is NOT_RUN, not a clean run (rule 43: a check may
    # not print NOT_RUN and exit 0). The missing input is named, and the code says the same thing as the words.
    print("identity_chain NOT_RUN missing input: sidecar absent (%s); I2 and I5 were not measured" % pair_path)
    sys.exit(3)
pair = json.load(open(pair_path))
sc = pair.get("sidecar", {})
ok2 = sc.get("glyphs") == len(set_["glyphs"]) and sc.get("hash") == "synthetic-sidecar-v1"
ok5 = pair.get("glyph") in ids
print("identity_chain I2 %s" % ("PASS" if ok2 else "FAIL"))
print("identity_chain I5 %s" % ("PASS" if ok5 else "FAIL"))
sys.exit(0 if (ok2 and ok5) else 1)
