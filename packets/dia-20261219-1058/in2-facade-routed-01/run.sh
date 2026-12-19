#!/bin/sh
# One command. Standard library only, no bytecode beside the payload.
# GOR_ROOT must point at a gor checkout; REV is the revision the table was generated at.
set -e
cd "$(dirname "$0")/files/routed"
PYTHONDONTWRITEBYTECODE=1 python3 routed_names.py "${GOR_ROOT:?set GOR_ROOT to a gor checkout}" "${REV:-a8153e1a6654b3c6143a6669b77055cef88b3b69}" > .regen.tsv
cmp -s .regen.tsv routed-names.tsv || { echo "REGEN_MISMATCH"; exit 1; }
echo "REGEN_IDENTICAL"
PYTHONDONTWRITEBYTECODE=1 python3 ledger_from_table.py routed-names.tsv inventory-rows.tsv .ledger.tsv
