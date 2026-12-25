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
# implement-report-unsaved-mailing-layout: a save that fails says so in the panel it already has
set -uo pipefail
cd "$(dirname "$0")" || exit 1
tmp=$(mktemp)
out=$(python3 files/check.py files/slices 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ')
[ "$rc" -ne 0 ] && echo "MAIN arm failed rc=$rc"
while IFS="$(printf '\t')" read -r arm expect; do
    [ "$arm" = "arm" ] && continue
    python3 files/check.py "files/fixture/$arm" > "$tmp" 2>&1; arc=$?
    if grep -q "^CHECK $expect FAIL " "$tmp"; then
        echo "REVERSE $arm RED on its own diagnosis ($expect)"
    else
        echo "REVERSE $arm did not show its own diagnosis ($expect) - any other failure is not this arm's evidence"
        rc=1
    fi
done < files/arms.tsv
rm -f "$tmp"
echo "== patched-file check (the card's fifth criterion): python3 files/check-patched.py <dir with admin-mailing.js>"
python3 files/check-patched.py files/fixture/fixed > "$tmp" 2>&1; prc=$?
if grep -q '^PATCHED OK' "$tmp"; then echo "PATCHED fixed arm OK"; else echo "PATCHED fixed arm did not pass:"; cat "$tmp"; rc=1; fi
python3 files/check-patched.py files/fixture/broken > "$tmp" 2>&1
if grep -q '^CHECK no-or-between-the-two-reasons FAIL ' "$tmp"; then echo "PATCHED broken arm RED on its own diagnosis (no-or-between-the-two-reasons)"; else echo "PATCHED broken arm did not show its own diagnosis - any other failure is not this arm's evidence"; rc=1; fi
rm -f "$tmp"
echo "RECEIPT implement-report-unsaved-mailing-layout checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
