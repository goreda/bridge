#!/usr/bin/env bash
# Tests for swift-typecheck-gate.sh: what the gate calls clean, warns about, and calls red.
#
# The gate's own rule (owner 2026-12-22, via main): TEMIZ only when the compiler exited 0 and said
# nothing at all; warnings are named and counted and stay green; any other output is red.
# GATE=/path/to/gate.sh runs the suite against another copy (used for the mutation checks).
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
gate=${GATE:-$here/swift-typecheck-gate.sh}
work=$(mktemp -d) || exit 2
trap 'rm -rf -- "$work"' EXIT
printf 'let answer = 42\n' >"$work/ok.swift"
pass=0
fail=0
reds=()

stub() { # stub NAME BODY -> prints the stub path
    local path=$work/stub-$1.sh
    printf '#!/bin/bash\n%s\n' "$2" >"$path"
    chmod +x "$path"
    printf '%s' "$path"
}

# check NAME EXPECT_STATUS EXPECT_SUBSTRING FORBID_SUBSTRING STUB_PATH ARGS...
check() {
    local name=$1 want_status=$2 want=$3 forbid=$4 stub_path=$5
    shift 5
    local out status
    out=$(SWIFTC="$stub_path" bash "$gate" "$@" 2>&1)
    status=$?
    if [[ $status != "$want_status" ]]; then
        fail=$((fail + 1))
        reds+=("$name: exit $status, wanted $want_status :: $(printf '%s' "$out" | tr '\n' '|')")
        return
    fi
    if [[ -n $want && $out != *"$want"* ]]; then
        fail=$((fail + 1))
        reds+=("$name: output missing [$want] :: $(printf '%s' "$out" | tr '\n' '|')")
        return
    fi
    if [[ -n $forbid && $out == *"$forbid"* ]]; then
        fail=$((fail + 1))
        reds+=("$name: output must not contain [$forbid] :: $(printf '%s' "$out" | tr '\n' '|')")
        return
    fi
    pass=$((pass + 1))
}

check_run() { # check_run NAME STATUS WANT FORBID COMPILER_BODY
    local name=$1 want_status=$2 want=$3 forbid=$4 body=$5
    check "run/$name" "$want_status" "$want" "$forbid" "$(stub "$name" "$body")" "$work/ok.swift"
}

check_capture() { # check_capture NAME STATUS WANT FORBID CAPTURE_TEXT
    local name=$1 want_status=$2 want=$3 forbid=$4 text=$5
    local capture=$work/$name.txt
    printf '%s' "$text" >"$capture"
    check "diagnostics/$name" "$want_status" "$want" "$forbid" "$(stub "$name" 'exit 0')" --diagnostics "$capture"
}

# A compiler run: the exit status is evidence.
check_run clean 0 'TEMIZ' 'WARNS' 'exit 0'
check_run warning 0 'WARNS 1' 'TEMIZ' 'echo "Sources/a.swift:3:9: warning: variable x was never used"; exit 0'
check_run progress 1 'GATE compiler-said-something' 'TEMIZ' 'echo "Compiling Sources/a.swift"; exit 0'
check_run located 1 'Sources/a.swift:7:11: error: cannot find value' 'TEMIZ' 'echo "Sources/a.swift:7:11: error: cannot find value"; exit 1'
check_run unlocated 1 'GATE unclassified-error' 'TEMIZ' 'echo "error: something broke"; exit 1'
check_run silent-failure 1 'GATE non-zero-exit-without-diagnostic rc=1' 'TEMIZ' 'exit 1'

# --diagnostics classifies a supplied capture; it has no run to claim anything about.
check_capture empty 0 'GATE diagnostics-empty' 'unclassified-error' ''
check_capture warning 0 'WARNS 1' '' 'Sources/a.swift:3:9: warning: variable x was never used
'
check_capture progress 1 'GATE compiler-said-something' 'TEMIZ' 'Compiling Sources/a.swift
'
check_capture located 1 'Sources/a.swift:7:11: error: cannot find value' '' 'Sources/a.swift:7:11: error: cannot find value
'
check_capture unlocated 1 'GATE unclassified-error' '' 'error: something broke
'

printf 'tests: %s passed, %s failed\n' "$pass" "$fail"
for red in "${reds[@]}"; do printf 'RED %s\n' "$red"; done
[[ $fail == 0 ]]
