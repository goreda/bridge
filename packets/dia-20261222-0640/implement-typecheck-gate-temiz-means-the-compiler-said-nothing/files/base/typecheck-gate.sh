#!/usr/bin/env bash
# synthetic base: the desk's model of the type-check gate's contract. No byte here is copied from the product file; it
# carries the same contract - a per-file mode and a --diagnostics mode, the compiler's own file:line:col lines, and TEMIZ
# for a run the gate found nothing to report in - so the change this card asks for can be measured on a base that can live
# on a public bridge.
set -uo pipefail
SW=${SWIFTC:-swiftc}
ERR='^[^ ].*:[0-9]+:[0-9]+: error: '
UNLOCATED='(^|[[:space:]])(fatal )?error:'
rc=0
classify() {
    local text="$1" tag="$2" errs
    errs=$(printf '%s\n' "$text" | grep -E "$ERR")
    if [ -n "$errs" ]; then
        printf '%s\n' "$errs"
        return 1
    fi
    if printf '%s\n' "$text" | grep -qE "$UNLOCATED"; then
        printf '%s\n' "$text"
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
