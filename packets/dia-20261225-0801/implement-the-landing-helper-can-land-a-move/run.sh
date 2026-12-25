#!/bin/bash
# the witness lands four patches through the helper in a scratch repository, then proves the helper still refuses a
# genuinely mismatched one. Check 4 is red at the cut: the helper refuses every move.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
python3 files/check.py "$@"
