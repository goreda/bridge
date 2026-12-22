#!/bin/bash
# The gate: type-check Swift sources and say CLEAN only when the compiler said nothing.
#   gate <file>...            type-check each file
#   gate --diagnostics FILE   classify a captured compiler output (a recorded build failure)
set -uo pipefail
SW=${SWIFTC:-$HOME/.swift-check/swift-6.0.3-RELEASE-ubuntu22.04/usr/bin/swiftc}
ERR='^[^ ].*:[0-9]+:[0-9]+: error: '
rc=0
classify() {
    local text="$1" tag="$2"
    local errs
    errs=$(printf '%s\n' "$text" | grep -E "$ERR")
    if [ -n "$errs" ]; then
        printf '%s\n' "$errs"
        return 1
    fi
    if printf '%s\n' "$text" | grep -q 'error:'; then
        printf '%s\n' "$text" | grep 'error:' | head -5
        echo "GATE unclassified-error $tag"
        return 1
    fi
    echo "TEMIZ $tag"
    return 0
}
if [ "${1:-}" = "--diagnostics" ]; then
    # A capture that is absent, a directory or unreadable is not silence from the compiler: the gate has read nothing, and
    # reading nothing must never be reported as CLEAN. Only a capture that exists, is readable and is empty is silence.
    f=${2:-}
    if [ -z "$f" ] || [ ! -f "$f" ]; then
        echo "GATE no-capture ${f:-<no path>}"
        exit 1
    fi
    if [ ! -r "$f" ]; then
        echo "GATE no-capture $f"
        exit 1
    fi
    if [ ! -s "$f" ]; then echo "GATE no-capture $f"; exit 1; fi
    classify "$(cat "$f")" "$f" || rc=1
    exit $rc
fi
# The same rule one level up: a compiler that is not there has said nothing either, and that is not CLEAN.
if [ ! -x "$SW" ]; then
    echo "GATE no-compiler $SW"
    exit 1
fi
for f in "$@"; do
    out=$("$SW" -typecheck "$f" 2>&1); s=$?
    if ! classify "$out" "$f"; then rc=1
    elif [ "$s" -ne 0 ]; then
        echo "GATE non-zero-exit-without-diagnostic rc=$s $f"
        rc=1
    fi
done
exit $rc
