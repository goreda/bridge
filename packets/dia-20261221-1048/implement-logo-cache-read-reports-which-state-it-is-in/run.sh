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
# implement-logo-cache-read-reports-which-state-it-is-in: read-only checks on the shipped bytes, plus one green and one red fixture
set -uo pipefail
cd "$(dirname "$0")" || exit 1
tmp=$(mktemp)
out=$(python3 files/check.py files/slices/logo-library.js baseline 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ')
[ "$rc" -ne 0 ] && echo "MAIN arm failed rc=$rc"
while IFS="$(printf '\t')" read -r arm mode expect; do
    [ "$arm" = "arm" ] && continue
    python3 files/check.py "files/fixture/$arm/logo-library.js" "$mode" > "$tmp" 2>&1; arc=$?
    if [ "$expect" = "-" ]; then
        if [ "$arc" -eq 0 ]; then echo "FIXTURE $arm GREEN as expected"; else echo "FIXTURE $arm should be green and is not"; rc=1; fi
    elif grep -q "^CHECK $expect FAIL " "$tmp"; then
        echo "REVERSE $arm RED on its own diagnosis ($expect)"
    else
        echo "REVERSE $arm did not show its own diagnosis ($expect) - any other failure is not this arm's evidence"
        rc=1
    fi
done < files/arms.tsv
rm -f "$tmp"
echo "RECEIPT implement-logo-cache-read-reports-which-state-it-is-in checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
