#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: a complete proof reclaims, and says so by registration id"
out=$(python3 files/ledger.py files/ledger-clean.json 2>&1); rc=$?
printf '%s\n' "$out"
printf '%s\n' "$out" | grep -q "reclaim=41 verdict=RECLAIMED" || { echo "CLEAN_RECLAIM_MISSING"; fails=$((fails+1)); }
[ "$rc" -eq 0 ] || { echo "CLEAN_LEDGER_FAILED rc=$rc"; fails=$((fails+1)); }
echo "case 2: red arm, a reclaim without a producer witness is refused by name"
if out2=$(python3 files/ledger.py files/ledger-unsafe.json 2>&1); then echo "UNSAFE_ARM_DID_NOT_FIRE"; fails=$((fails+1)); else
  printf '%s\n' "$out2" | grep -q "verdict=REFUSED PRODUCER_NOT_WITNESSED" && echo "OK proof arm" || { echo "PROOF_ARM_WRONG_REASON"; printf '%s\n' "$out2"; fails=$((fails+1)); }; fi
echo "case 3: red arm, a reclaim taken while the proof is incomplete is named unsafe"
printf '%s\n' "$out2" | grep -q "verdict=UNSAFE_RECLAIM" && echo "OK unsafe arm" || { echo "UNSAFE_ARM_WRONG_REASON"; fails=$((fails+1)); }
echo "case 4: red arm, drained readers are required"
python3 - <<'PY' > /tmp/ledger-nodrain.json
import json
print(json.dumps({"records": [{"registrationID": 44, "generation": 1, "disposeStatus": 0, "readersDrained": 0, "producerWitnessed": 1, "receiptGeneration": 1, "reclaimed": False}]}))
PY
if out4=$(python3 files/ledger.py /tmp/ledger-nodrain.json 2>&1); then echo "DRAIN_ARM_DID_NOT_FIRE"; fails=$((fails+1)); else
  printf '%s\n' "$out4" | grep -q "verdict=REFUSED READERS_NOT_DRAINED" && echo "OK drain arm" || { echo "DRAIN_ARM_WRONG_REASON"; fails=$((fails+1)); }; fi
echo "checks=5 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
