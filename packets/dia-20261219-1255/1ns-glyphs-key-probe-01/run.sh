#!/bin/sh
# One command. Standard library only, no bytecode beside the payload.
set -e
cd "$(dirname "$0")/files/probe"
export PYTHONDONTWRITEBYTECODE=1
IMPORTS=$(python3 glyphs_probe.py --imports)
echo "$IMPORTS"
if [ "$IMPORTS" != "IMPORTS ast os sys" ]; then
  echo "SELFTEST_FAILED unexpected import: $IMPORTS"
  exit 1
fi
python3 glyphs_probe.py --self-check
python3 glyphs_probe.py --report fixtures/external-v3.glyphs
python3 glyphs_probe.py --report fixtures/control-v3-nostems.glyphs
