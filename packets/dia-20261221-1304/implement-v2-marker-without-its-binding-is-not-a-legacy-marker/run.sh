#!/bin/bash
if [ -z "${PUBLIC_SURFACE_STAGE:-}" ]; then
    HERE=$(cd "$(dirname "$0")" && pwd)
    PAYLOAD="${PAYLOAD_DIR:-$HERE/files/private}"
    if [ ! -d "$PAYLOAD" ]; then
        echo "PRIVATE_PAYLOAD_REQUIRED the source this card reads is not on the public bridge; run with PAYLOAD_DIR set"
        exit 3
    fi
    WORK=$(mktemp -d)
    cp -a "$HERE"/. "$WORK"/
    cp -a "$PAYLOAD"/. "$WORK"/
    PUBLIC_SURFACE_STAGE=1 exec bash "$WORK/run.sh"
fi
# implement-v2-marker-without-its-binding-is-not-a-legacy-marker: the bytes the card names, one green fixture, one red arm per kind.
# Each red arm must fail exactly one check - its own - and pass the others. "text" arms move a branch, "payload" arms move a value.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
tmp=$(mktemp)
out=$(node files/check.mjs files/slices/wipe-recovery.js baseline 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ')
[ "$rc" -ne 0 ] && echo "MAIN arm failed rc=$rc"
while IFS="$(printf '\t')" read -r arm mode expect kind; do
    [ "$arm" = "arm" ] && continue
    node files/check.mjs "files/fixture/$arm/wipe-recovery.js" "$mode" > "$tmp" 2>&1; arc=$?
    ncheck=$(grep -c '^CHECK ' "$tmp"); nfail=$(grep -c '^CHECK .* FAIL ' "$tmp")
    if [ "$expect" = "-" ]; then
        if [ "$arc" -eq 0 ]; then echo "FIXTURE $arm GREEN as expected ($ncheck checks)"; else echo "FIXTURE $arm should be green and is not"; cat "$tmp"; rc=1; fi
    elif [ "$nfail" -eq 1 ] && grep -q "^CHECK $expect FAIL " "$tmp"; then
        echo "REVERSE $arm [$kind arm] RED on its own diagnosis only ($expect), the other $(( ncheck - 1 )) checks pass"
    else
        echo "REVERSE $arm [$kind arm] is not isolated: $nfail check(s) failed, expected exactly 1 ($expect)"
        grep '^CHECK .* FAIL ' "$tmp"; rc=1
    fi
done < files/arms.tsv
rm -f "$tmp"
echo "RECEIPT implement-v2-marker-without-its-binding-is-not-a-legacy-marker checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
