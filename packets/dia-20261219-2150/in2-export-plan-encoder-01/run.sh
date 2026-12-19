#!/bin/sh
# One command. Standard library only.
#
# What this proves: the validator accepts the expected verdict set and refuses three mutations of it, each for its
# own named reason. It does not read the corpus; that is the card.
set -e
cd "$(dirname "$0")/files"
export PYTHONDONTWRITEBYTECODE=1
checks=0
ok() { checks=$((checks + 1)); echo "CHECK_OK $1"; }
bad() { echo "SELFTEST_FAILED $1"; exit 1; }

python3 - <<'PY'
import json
rows = [l.split("\t") for l in open("expected/verdicts.tsv").read().splitlines()[1:] if l.strip()]
logs = [{"log": r[0], "plan_codec": r[1], "opened_codec": r[2], "receipt_encoders": r[3], "verdict": r[4]} for r in rows]
json.dump({"logs": logs}, open("/tmp/exp-green.json", "w"))
flip = [dict(x) for x in logs]
for x in flip:
    if x["verdict"] == "GREEN":
        x["verdict"] = "RED"
json.dump({"logs": flip}, open("/tmp/exp-flip.json", "w"))
drop = [dict(x) for x in logs][:-1]
json.dump({"logs": drop}, open("/tmp/exp-drop.json", "w"))
merge = [dict(x) for x in logs]
for x in merge:
    x["plan_codec"] = "x265"
    x["opened_codec"] = "x265"
json.dump({"logs": merge}, open("/tmp/exp-merge.json", "w"))
PY
ok "four submissions written from the expected set"

if python3 validate.py /tmp/exp-green.json > /tmp/v-green.out 2>&1; then
  grep -q '^ACCEPTED logs=2$' /tmp/v-green.out || bad "green arm did not print ACCEPTED logs=2: $(tail -1 /tmp/v-green.out)"
  ok "green arm accepted with logs=2"
else
  bad "green arm was refused: $(tail -1 /tmp/v-green.out)"
fi

if python3 validate.py /tmp/exp-flip.json > /tmp/v-flip.out 2>&1; then bad "a flipped verdict was accepted"; fi
grep -q 'verdict set differs' /tmp/v-flip.out || bad "the flipped arm was refused for the wrong reason: $(tail -2 /tmp/v-flip.out)"
ok "red arm 1: a flipped verdict is refused as a set difference"

if python3 validate.py /tmp/exp-drop.json > /tmp/v-drop.out 2>&1; then bad "a dropped log was accepted"; fi
grep -q 'verdict set differs' /tmp/v-drop.out || bad "the dropped arm was refused for the wrong reason: $(tail -2 /tmp/v-drop.out)"
ok "red arm 2: a dropped log is refused as a set difference"

if python3 validate.py /tmp/exp-merge.json > /tmp/v-merge.out 2>&1; then bad "a reading that merges the plan and the opened encoder was accepted"; fi
grep -q 'plan and opened agree' /tmp/v-merge.out || grep -q 'verdict set differs' /tmp/v-merge.out || bad "the merge arm was refused for the wrong reason: $(tail -2 /tmp/v-merge.out)"
ok "red arm 3: a reading that loses the plan/opened difference is refused"

echo "SELFTEST_OK checks=$checks cases=3"
