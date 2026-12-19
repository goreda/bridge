#!/bin/sh
# One command. Standard library only, no bytecode beside the payload.
set -e
cd "$(dirname "$0")/files/audit"
ROOT=$(cd ../../../../.. && pwd)
export PYTHONDONTWRITEBYTECODE=1
python3 audit.py --self-check
python3 audit.py --root "$ROOT" --list
