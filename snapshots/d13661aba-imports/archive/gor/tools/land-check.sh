#!/bin/bash
# The step between "the patch applies" and "the push". Run from archive/gor.
#
# Written 2026-12-19 after a landing (350296942) changed a pinned file without carrying its ledger
# row: the rule existed, the gate did not run at that commit, and the tip went red for two station
# tests. A rule that is only remembered is not a step. This one is a command, and a red result means
# no push - a red tip hands the repair to the next person.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 2
rc=0
# An uncommitted change is a state, and a state nobody prints is a state that does not exist: an
# AA block or a patch can sit in the worktree while every gate runs green around it. Printed first,
# every run, so it cannot be forgotten and cannot be mistaken for landed.
dirty=$(git status --porcelain 2>/dev/null | sed 's/^...//')
ndirty=$(printf '%s\n' "$dirty" | sed '/^$/d' | wc -l | tr -d ' ')
if [ "$ndirty" -eq 0 ]; then
  echo "TREE clean"
else
  echo "TREE_DIRTY $ndirty file(s): $(printf '%s\n' "$dirty" | sed '/^$/d' | head -5 | tr '\n' ' ')"
fi
run() {
  local name="$1"; shift
  local out; out=$("$@" 2>&1); local r=$?
  printf '%-28s rc=%s  %s\n' "$name" "$r" "$(printf '%s\n' "$out" | tail -1 | cut -c1-90)"
  [ "$r" -ne 0 ] && rc=1
  return 0
}
run structure_tests python3 tools/structure_tests.py --root . --baseline architecture/structure-tests-known-red.tsv
run import_order python3 tools/check-import-order.py   # one import per module per file; a duplicate was live at 2026-12-20
run delivery_manifest python3 Tests/Architecture/manifest_tree_test.py --head-only   # the row the installer's INTEGRITY check reads
run test_gate_manifest python3 tools/test_gate_manifest.py --check
run workflow_step_ids python3 Tests/Structure/workflow_step_ids_test.py
run ledger_sync python3 Tests/Structure/retirement_ledger_sync_test.py
run guard_check python3 tools/guard_check.py
if [ "$rc" -eq 0 ]; then
  echo "LAND_CHECK green: push"
else
  echo "LAND_CHECK red: no push"
fi
exit "$rc"
