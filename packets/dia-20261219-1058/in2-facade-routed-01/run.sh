#!/bin/sh
# One command. Standard library only, no bytecode beside the payload.
# GOR_ROOT must point at a gor checkout; REV is the revision the tables were generated at.
set -e
cd "$(dirname "$0")/files/routed"
REV="${REV:-a8153e1a6654b3c6143a6669b77055cef88b3b69}"
PYTHONDONTWRITEBYTECODE=1 python3 routed_names.py "${GOR_ROOT:?set GOR_ROOT to a gor checkout}" "$REV" > .regen-names.tsv
cmp -s .regen-names.tsv routed-names.tsv || { echo "REGEN_MISMATCH names"; exit 1; }
PYTHONDONTWRITEBYTECODE=1 python3 routed_names.py "${GOR_ROOT:?}" "$REV" --sites > .regen-sites.tsv
cmp -s .regen-sites.tsv routed-sites.tsv || { echo "REGEN_MISMATCH sites"; exit 1; }
echo "REGEN_IDENTICAL names+ "
PYTHONDONTWRITEBYTECODE=1 python3 ledger_from_table.py routed-names.tsv inventory-rows.tsv .ledger.tsv
PYTHONDONTWRITEBYTECODE=1 python3 sites_check.py routed-sites.tsv
