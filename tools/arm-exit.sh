#!/bin/sh
# arm-exit.sh - run ONE arm and read its exit code directly.
#
# `cmd | grep ...; echo rc=$?` prints grep's status, not cmd's. Measured 2026-12-31: a four-arm measurement read the
# pipe and reported rc=0 for arms that were red. Here the output goes to a file and the exit code is read from the
# command itself, so no pipe ever sits between the gate and the shell's status.
#
# Usage: tools/arm-exit.sh <command> [args...]
# Prints one line: arm_rc=<n> out=<path>
#
# Exits 0 whatever the arm did. An arm that is supposed to be red would otherwise stop the measurement it is part of;
# the result is arm_rc. A missing command is the one thing that exits non-zero (2), because that is a broken
# measurement rather than a result.
#
# See docs/bridge/GATE-MEASUREMENT-RULES.md rule 3. This file is not parsed by any gate.
set -u
if [ "$#" -eq 0 ]; then
  echo "arm-exit: no command given - an arm is a command, and nothing was measured" >&2
  exit 2
fi
out=$(mktemp "${TMPDIR:-/tmp}/arm-exit.XXXXXX") || exit 2
"$@" >"$out" 2>&1
rc=$?
echo "arm_rc=$rc out=$out"
exit 0
