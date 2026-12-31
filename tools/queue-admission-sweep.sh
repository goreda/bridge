#!/bin/sh
# The whole-tree queue-admission reading, as one command with one named line.
#
# Why this file exists (main, 2026-12-31 13:41): check-queue-admission is called by prepush with --ref/--changed scope, so it
# only ever judges the packets a push touches. A card refused nine times sat red for hours and three pushes passed without
# seeing it, because none of them touched a packet. The gate was right the whole time; nobody called it over the tree.
#
# This is the call the daily 07:00 sweep makes, and it prints its own line so a sweep that runs and finds nothing says so
# instead of passing quietly.
#
# NOT `--all`: this gate has no such flag. It reads `--ref <dirs...>` for a scoped run and treats any bare argument as a
# packet directory - so `--all` would be measured as a packet named "--all" (one directory, no cut date, judged zero).
# The whole-tree run is the bare command, which is what this script runs.
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
out=$(cd "$root" && python3 tools/check-queue-admission.py 2>&1)
rc=$?
line=$(printf '%s\n' "$out" | grep -E '^verdict=' | tail -1)
[ -z "$line" ] && line=$(printf '%s\n' "$out" | tail -1)
get() { printf '%s\n' "$line" | sed -n "s/.*[ ]$1=\([^ ]*\).*/\1/p"; }
echo "QUEUE_ADMISSION_SWEEP packets=$(get packets) judged=$(get judged) ok=$(get ok) red=$(get red) not_runnable=$(get not_runnable) closed_red=$(get closed_red) legacy=$(get legacy) rc=$rc"
printf '%s\n' "$out"
exit $rc
