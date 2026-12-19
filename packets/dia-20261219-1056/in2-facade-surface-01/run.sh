#!/bin/sh
# One command. Standard library only, no bytecode beside the payload.
set -e
cd "$(dirname "$0")/files/facade"
PYTHONDONTWRITEBYTECODE=1 exec python3 ledger_check.py surface-rows.tsv example-ledger.tsv inventory.py
