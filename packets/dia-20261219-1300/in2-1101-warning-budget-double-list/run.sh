#!/bin/sh
# One command. Standard library only, no bytecode beside the payload.
set -e
cd "$(dirname "$0")/files/budget"
export PYTHONDONTWRITEBYTECODE=1
python3 report.py --self-check
python3 report.py --run
