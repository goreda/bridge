#!/bin/sh
set -eu
top=$(git rev-parse --show-toplevel)
input=$(mktemp)
trap 'rm -f "$input"' EXIT HUP INT TERM
cat > "$input"
python3 "$top/archive/gor/tools/structure_growth_guard.py" < "$input"
python3 "$top/archive/gor/tools/verify-push-delivery.py" < "$input"
# The test gate manifest goes stale on its own: it records every suite's gate, runner and test-file
# count, so a landing that adds a suite or a case file leaves it behind without touching it. That is
# exactly what reached the owner on 2026-12-14 - the delivered tree failed its own selftest at
# test-gate-manifest and the install rolled back, 59 paths. Run the same check the selftest runs, on
# the tree being pushed, before the push instead of after.
(cd "$top/archive/gor" && python3 tools/test_gate_manifest.py)
