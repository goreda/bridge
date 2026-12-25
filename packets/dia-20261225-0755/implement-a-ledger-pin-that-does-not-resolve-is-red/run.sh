#!/bin/bash
# the witness measures the resolution rule on the shipped fixtures, scans the live ledger, and then measures the gate the
# card asks for. Checks 5 and 6 are red at the cut: the gate does not exist yet.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
python3 files/check.py "$@"
