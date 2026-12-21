#!/bin/bash
# implement-overlay-trace-reports-the-edge-it-leaves: every trace row is measured, and the edge is named
set -uo pipefail
cd "$(dirname "$0")" || exit 1
rc=0; fails=0
out=$(python3 files/checker/overlay-trace.py files/fixture/traces.tsv 2>&1); printf '%s\n' "$out"
chk() { if [ "$2" -eq 0 ]; then echo "PASS $1 $3"; else echo "FAIL $1 $3"; fails=$((fails+1)); fi; }
printf '%s\n' "$out" | grep -q '^OUTSIDE zoom-fov6-rail-off-centre top=270' && c1=0 || c1=1
chk adds-names-the-edge-a-box-leaves $c1 "the 0039 case leaves the top by 270"
{ printf '%s\n' "$out" | grep -q '^OUTSIDE pip-exit-right right=180' && printf '%s\n' "$out" | grep -q '^OUTSIDE fullscreen-exit-bottom bottom=120'; } && c2=0 || c2=1
chk adds-names-every-edge-it-leaves $c2 "the right and the bottom are named too"
printf '%s\n' "$out" | grep -q '^INSIDE boundary-touching' && c3=0 || c3=1
chk keeps-a-box-on-the-boundary-is-inside $c3 "touching the edge is inside"
printf '%s\n' "$out" | grep -q '^INSIDE zoom-fov6-rail-centred' && c4=0 || c4=1
chk keeps-an-inside-box-says-inside $c4 "the centred rail is inside"
python3 files/check.py | sed 's/^/TEXT /'
tfails=$(python3 files/check.py | grep -c '^CHECK .* FAIL '); tpass=$(python3 files/check.py | grep -c '^CHECK .* PASS')
[ "$tfails" -eq 0 ] || fails=$((fails+tfails))
[ "$fails" -eq 0 ] || rc=1
while IFS="$(printf '\t')" read -r arm expect; do
    [ "$arm" = "arm" ] && continue
    a=$(python3 "files/$arm/overlay-trace.py" files/fixture/traces.tsv 2>&1)
    af=0
    case "$expect" in
      adds-names-the-edge-a-box-leaves) printf '%s\n' "$a" | grep -q '^OUTSIDE zoom-fov6-rail-off-centre top=270' || af=1 ;;
      adds-names-every-edge-it-leaves) printf '%s\n' "$a" | grep -q 'right=180' || af=1 ;;
      keeps-a-box-on-the-boundary-is-inside) printf '%s\n' "$a" | grep -q '^INSIDE boundary-touching' || af=1 ;;
    esac
    if [ "$af" -eq 1 ]; then echo "REVERSE $arm RED on its own diagnosis only ($expect), 1 of $((4 + tpass))"
    else echo "REVERSE $arm did not isolate its own diagnosis ($expect)"; rc=1; fi
done < files/arms.tsv
echo "RECEIPT implement-overlay-trace-reports-the-edge-it-leaves checks=$((4 + tpass)) fail=$fails"
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
