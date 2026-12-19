#!/bin/sh
# One command. Standard library only, no bytecode beside the payload.
set -e
cd "$(dirname "$0")/files/bow"
export PYTHONDONTWRITEBYTECODE=1
if find . -name '*.pyc' -o -name '__pycache__' | grep -q .; then
  echo "SELFTEST_FAILED bytecode or cache file beside the payload"
  exit 1
fi
python3 capture.py --self-check
python3 capture.py --report
if python3 capture.py --report --degrees 0 > /dev/null 2>&1; then
  echo "SELFTEST_FAILED the corner-rule mutation was not caught"
  exit 1
fi
echo "REDARM_OK degrees=0 -> CONTROL_FAILED"
