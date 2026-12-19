#!/bin/sh
# One command. Standard library only.
#
# What this proves: the four scenarios in this packet read their values out of the fixture lines and produce the
# verdicts the arithmetic gives, and a loosened max flips exactly the scenario it loosens. It does not run the rig
# and it does not hold the corpus.
set -e
cd "$(dirname "$0")/files"
export PYTHONDONTWRITEBYTECODE=1
checks=0
ok() { checks=$((checks + 1)); echo "CHECK_OK $1"; }
bad() { echo "SELFTEST_FAILED $1"; exit 1; }

python3 check.py > /tmp/speed.out 2>&1 || bad "the checker refused the fixtures: $(tail -1 /tmp/speed.out)"
cat /tmp/speed.out
tail -n +2 /tmp/speed.out > /tmp/speed-rows.txt
tail -n +2 expected/verdicts.tsv > /tmp/exp-rows.txt
diff /tmp/speed-rows.txt /tmp/exp-rows.txt > /dev/null || bad "the recomputed verdicts are not the expected ones"
ok "the four verdicts recomputed from the fixture lines match expected/verdicts.tsv"

grep -q '^export.render.readback	16.6	2	RED$' /tmp/speed.out || bad "the readback scenario did not go RED at 16.6 against a max of 2"
grep -q '^export.convert.sws	9.1	5	RED$' /tmp/speed.out || bad "the sws scenario did not go RED at 9.1 against a max of 5"
ok "both scenarios the fixture exceeds are RED, with the value and the max on the row"

grep -q '^export.frame.wall_ms	99.8	120	GREEN$' /tmp/speed.out || bad "the wall budget did not come out GREEN at 99.8 against 120"
grep -q '^export.encode.libavcodec	49.0	60	GREEN$' /tmp/speed.out || bad "the libavcodec scenario did not come out GREEN at 49.0 against 60"
ok "both scenarios the fixture stays inside are GREEN, so the set discriminates and is not red by construction"

cp scenarios/export-speed.json /tmp/loose.json
python3 - <<'PY'
import json
d = json.load(open("/tmp/loose.json"))
for s in d["scenarios"]:
    if s["id"] == "export.render.readback":
        s["expect"]["max"] = 20
json.dump(d, open("/tmp/loose.json", "w"), indent=2)
PY
cp scenarios/export-speed.json /tmp/keep.json && cp /tmp/loose.json scenarios/export-speed.json
python3 check.py > /tmp/speed-loose.out 2>&1 || bad "the checker refused the loosened scenarios"
cp /tmp/keep.json scenarios/export-speed.json
grep -q '^export.render.readback	16.6	20	GREEN$' /tmp/speed-loose.out || bad "loosening the readback max did not flip that scenario"
grep -q '^export.convert.sws	9.1	5	RED$' /tmp/speed-loose.out || bad "loosening the readback max moved the sws scenario too"
ok "a loosened max flips only its own scenario, so each verdict is decided by its own row"

echo "SELFTEST_OK checks=$checks cases=3"
