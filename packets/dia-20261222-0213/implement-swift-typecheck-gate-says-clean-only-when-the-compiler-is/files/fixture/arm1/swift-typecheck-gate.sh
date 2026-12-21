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
        errs=$(printf '%s\n' "$errs" | sed -E 's/^[^:]+:[0-9]+:[0-9]+: //')   # arm1: the location is dropped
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
    classify "$(cat "$2")" "$2" || rc=1
    exit $rc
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
