#!/bin/sh
# One command. Standard library only, no bytecode beside the payload.
set -e
cd "$(dirname "$0")/files/ring"
export PYTHONDONTWRITEBYTECODE=1
if find . -name '*.pyc' -o -name '__pycache__' | grep -q .; then
  echo "SELFTEST_FAILED fixture carries bytecode or cache files"
  exit 1
fi
python3 area.py --self-check
python3 area.py
if python3 area.py --mutate endpoint-as-curve; then
  echo "SELFTEST_FAILED the mutation was not caught"
  exit 1
fi
echo "REDARM_OK mutation=endpoint-as-curve distinguishes=no exit=1"
