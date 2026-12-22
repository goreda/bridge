#!/usr/bin/env bash
# Tests for run.sh's summary classes: clean, warning, noise, located error, unlocated error, silent failure.
#
# run.sh must not pass a file just because it found no ": error:" row. RUN=/path/to/run.sh runs the
# suite against another copy (the rig carries its own); GATE is not involved - these are run.sh's counts.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
run=${RUN:-$here/run.sh}
work=$(mktemp -d) || exit 2
trap 'rm -rf -- "$work"' EXIT
printf 'let answer = 42\n' >"$work/ok.swift"
printf 'ok.swift\n' >"$work/manifest.txt"
printf 'gone.swift\n' >"$work/manifest-missing.txt"
pass=0
fail=0
reds=()

# check NAME WANT_STATUS WANT_TEXT FORBID_TEXT COMPILER_BODY [MANIFEST]
check() {
    local name=$1 want_status=$2 want=$3 forbid=$4 body=$5 manifest=${6:-$work/manifest.txt}
    local stub=$work/stub-$name.sh out status
    printf '#!/bin/bash\n%s\n' "$body" >"$stub"
    chmod +x "$stub"
    out=$(SWIFTC="$stub" bash "$run" --manifest "$manifest" --root "$work" 2>&1)
    status=$?
    if [ "$status" != "$want_status" ]; then
        fail=$((fail + 1))
        reds+=("$name: exit $status, wanted $want_status :: $(printf '%s' "$out" | tr '\n' '|')")
        return
    fi
    if [ -n "$want" ] && [ "${out#*"$want"}" = "$out" ]; then
        fail=$((fail + 1))
        reds+=("$name: summary missing [$want] :: $(printf '%s' "$out" | tr '\n' '|')")
        return
    fi
    if [ -n "$forbid" ] && [ "${out#*"$forbid"}" != "$out" ]; then
        fail=$((fail + 1))
        reds+=("$name: summary must not contain [$forbid] :: $(printf '%s' "$out" | tr '\n' '|')")
        return
    fi
    pass=$((pass + 1))
}

clean='errors=0 warnings=0 noise=0 unclassified=0 silent=0'
check clean 0 "$clean" '' 'exit 0'
check warning 0 'errors=0 warnings=1 noise=0 unclassified=0 silent=0' 'errors=1' 'echo "ok.swift:1:1: warning: variable x was never used"; exit 0'
check noise 1 'errors=0 warnings=0 noise=1 unclassified=0 silent=0' 'noise=0' 'echo "Compiling ok.swift"; exit 0'
check located 1 'errors=1' '' 'echo "ok.swift:1:5: error: cannot find value"; exit 1'
check unlocated 1 'unclassified=1' 'errors=1' 'echo "error: something broke"; exit 1'
check silent 1 'silent=1' 'errors=1' 'exit 1'
check missing-file 1 'missing=1' '' 'exit 0' "$work/manifest-missing.txt"

printf 'tests: %s passed, %s failed\n' "$pass" "$fail"
for red in "${reds[@]}"; do printf 'RED %s\n' "$red"; done
[ "$fail" -eq 0 ]
