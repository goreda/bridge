#!/bin/sh
# One command. Standard library only, no bytecode beside the payload.
set -e
cd "$(dirname "$0")/files/regen"
ROOT=$(cd ../../../../.. && pwd)
ROUTED="$ROOT/packets/dia-20261219-1058/in2-facade-routed-01/files/routed"
SHIPPED="$ROOT/snapshots/a8153e1a6654b3c6143a6669b77055cef88b3b69/archive/gor/Tests/PlayerBackend/mpv-surface.tsv"
REGEN="$ROOT/deliveries/gor-inventory-provenance-20261219/inventory-a8153e1a-regen.tsv"
export PYTHONDONTWRITEBYTECODE=1
python3 decide_regen.py --self-check
python3 decide_regen.py --inventory "$SHIPPED" --sites "$ROUTED/routed-sites.tsv" --names "$ROUTED/routed-names.tsv"
python3 decide_regen.py --inventory "$REGEN" --sites "$ROUTED/routed-sites.tsv" --names "$ROUTED/routed-names.tsv"
python3 decide_regen.py --compare "$REGEN" --inventory "$SHIPPED" --sites "$ROUTED/routed-sites.tsv" --names "$ROUTED/routed-names.tsv"
python3 decide_regen.py --changes --inventory "$SHIPPED" --compare "$REGEN" --sites "$ROUTED/routed-sites.tsv" --names "$ROUTED/routed-names.tsv" --out-dir .
