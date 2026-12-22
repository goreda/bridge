#!/bin/bash
# implement-overlay-trace-real-rows-from-the-owner-diag: every real row is measured, and the edge is named
set -uo pipefail
cd "$(dirname "$0")" || exit 1
rc=0; fails=0
out=$(python3 files/checker/overlay-trace.py files/trace/gor-diag-rects.tsv 2>&1); printf '%s\n' "$out"
chk() { if [ "$2" -eq 0 ]; then echo "PASS $1 $3"; else echo "FAIL $1 $3"; fails=$((fails+1)); fi; }
printf '%s\n' "$out" | grep -q '^OUTSIDE real-2438 top=104.3 bottom=104.3' && c1=0 || c1=1
chk adds-names-every-edge-it-leaves $c1 "the zoomed row leaves the top and the bottom, and both are named"
{ printf '%s\n' "$out" | grep -q '^OUTSIDE real-360 bottom=0.7' && printf '%s\n' "$out" | grep -q '^OUTSIDE real-788 bottom=1'; } && c2=0 || c2=1
chk adds-names-the-edge-a-box-leaves $c2 "the two rows that leave the bottom name it, with the amount the log's rects give"
printf '%s\n' "$out" | grep -q '^INSIDE real-2227' && c3=0 || c3=1
chk keeps-a-box-that-covers-the-window-is-inside $c3 "the row whose overlay is the window exactly is inside"
{ printf '%s\n' "$out" | grep -q '^INSIDE real-26' && printf '%s\n' "$out" | grep -q '^INSIDE real-387' && printf '%s\n' "$out" | grep -q '^INSIDE real-2231'; } && c4=0 || c4=1
chk keeps-an-inside-box-says-inside $c4 "the inset, the half-width and the letterboxed rows are inside"
python3 files/check.py | sed 's/^/TEXT /'
tfails=$(python3 files/check.py | grep -c '^CHECK .* FAIL '); tpass=$(python3 files/check.py | grep -c '^CHECK .* PASS')
[ "$tfails" -eq 0 ] || fails=$((fails+tfails))
[ "$fails" -eq 0 ] || rc=1
while IFS="$(printf '\t')" read -r arm expect; do
    [ "$arm" = "arm" ] && continue
    a=$(python3 "files/$arm/overlay-trace.py" files/trace/gor-diag-rects.tsv 2>&1)
    af=0
    case "$expect" in
      adds-names-the-edge-a-box-leaves) printf '%s\n' "$a" | grep -q '^OUTSIDE real-360 bottom=0.7' || af=1 ;;
      adds-names-every-edge-it-leaves) printf '%s\n' "$a" | grep -q 'bottom=0.7' || af=1 ;;
      keeps-a-box-that-covers-the-window-is-inside) printf '%s\n' "$a" | grep -q '^INSIDE real-2227' || af=1 ;;
    esac
    if [ "$af" -eq 1 ]; then echo "REVERSE $arm RED on its own diagnosis only ($expect), 1 of $((4 + tpass))"
    else echo "REVERSE $arm did not isolate its own diagnosis ($expect)"; rc=1; fi
done < files/arms.tsv
echo "RECEIPT implement-overlay-trace-real-rows-from-the-owner-diag checks=$((4 + tpass)) fail=$fails"
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
