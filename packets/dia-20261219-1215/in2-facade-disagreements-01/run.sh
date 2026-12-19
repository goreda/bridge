#!/bin/sh
# One command. Standard library only, no bytecode beside the payload.
set -e
cd "$(dirname "$0")/files/dis"
ROOT=$(cd ../../../../.. && pwd)
ROUTED="$ROOT/packets/dia-20261219-1058/in2-facade-routed-01/files/routed"
INV="$ROOT/deliveries/gor-inventory-provenance-20261219/inventory-a8153e1a-regen.tsv"
SHIPPED="$ROOT/snapshots/a8153e1a6654b3c6143a6669b77055cef88b3b69/archive/gor/Tests/PlayerBackend/mpv-surface.tsv"
export PYTHONDONTWRITEBYTECODE=1
python3 disagreements.py --self-check
python3 disagreements.py --inventory "$INV" --sites "$ROUTED/routed-sites.tsv" --shipped "$SHIPPED" --out-dir .
