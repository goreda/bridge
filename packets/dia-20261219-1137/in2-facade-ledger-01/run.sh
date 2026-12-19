#!/bin/sh
# One command. Standard library only, no bytecode beside the payload.
set -e
cd "$(dirname "$0")/files/ledger"
ROOT=$(cd ../../../../.. && pwd)
ROUTED="$ROOT/packets/dia-20261219-1058/in2-facade-routed-01/files/routed"
REGEN="$ROOT/deliveries/gor-inventory-provenance-20261219/inventory-a8153e1a-regen.tsv"
export PYTHONDONTWRITEBYTECODE=1
python3 ledger.py --self-check
python3 ledger.py --inventory "$REGEN" --sites "$ROUTED/routed-sites.tsv" --names "$ROUTED/routed-names.tsv" --out /tmp/ledger-run.tsv
python3 - <<'PY'
import hashlib
a=hashlib.sha256(open('/tmp/ledger-run.tsv','rb').read()).hexdigest()
b=hashlib.sha256(open('ledger.tsv','rb').read()).hexdigest()
print("LEDGER_REGEN %s" % ("IDENTICAL" if a==b else "DIFFERS %s %s" % (a[:12], b[:12])))
PY
