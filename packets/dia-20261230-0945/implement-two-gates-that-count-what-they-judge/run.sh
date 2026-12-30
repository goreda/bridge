#!/bin/bash
# The two gates' populations, measured where they stand. This run is the card's own measurement: at the cut it
# prints each gate's own line and fails, because one population is 1 and the other gate names rows it cannot find.
set -uo pipefail
cd "$(dirname "$0")/../../.." || exit 1
acc=$(python3 tools/check-accepted-has-a-writer.py 2>&1); acc_rc=$?
lb=$(python3 tools/check-landed-built.py 2>&1); lb_rc=$?
printf '%s\n' "$acc"
printf '%s\n' "$lb"
acc_n=$(printf '%s\n' "$acc" | grep -oE 'judged=[0-9]+' | head -1 | cut -d= -f2)
landed_n=$(printf '%s\n' "$lb" | grep -oE 'landed_rows=[0-9]+' | head -1 | cut -d= -f2)
missing=$(printf '%s\n' "$lb" | grep -c 'MARKER_MISSING' || true)
: "${acc_n:=0}"; : "${landed_n:=0}"
if [ "$acc_n" -eq 0 ]; then echo "GATE_EMPTY check-accepted-has-a-writer judged=0 - a pass over nothing is not a pass"; fi
if [ "$landed_n" -eq 0 ]; then echo "GATE_EMPTY check-landed-built landed_rows=0 - a pass over nothing is not a pass"; fi
if [ "$acc_n" -gt 0 ] && [ "$landed_n" -gt 0 ] && [ "$missing" -eq 0 ]; then
    echo "GATES_POPULATION_OK accepted_judged=$acc_n landed_rows=$landed_n markers_named=$landed_n markers_found=$landed_n"
    exit 0
fi
echo "GATES_POPULATION_RED accepted_judged=$acc_n landed_rows=$landed_n markers_missing=$missing - this is the state the card was cut in"
exit 1
