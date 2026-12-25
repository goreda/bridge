#!/bin/bash
# The witness reproduces the defect on this tree and says so in one line. Red at the cut is the point: the control
# fails and the sweep it drives counted zero packets, so the control cannot reach the case it asserts.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
python3 files/check.py "$@"
