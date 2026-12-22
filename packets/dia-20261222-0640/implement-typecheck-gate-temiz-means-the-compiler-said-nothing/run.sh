#!/bin/bash
# implement-typecheck-gate-temiz-means-the-compiler-said-nothing: CLEAN only when the compiler said nothing
set -uo pipefail
cd "$(dirname "$0")" || exit 1
rc=0
fails=0
chk() { if [ "$2" -eq 0 ]; then echo "PASS $1 $3"; else echo "FAIL $1 $3"; fails=$((fails+1)); fi; }
G=files/gate/typecheck-gate.sh
python3 files/check.py | sed 's/^/TEXT /'
tfails=$(python3 files/check.py | grep -c '^CHECK .* FAIL ')
[ "$tfails" -eq 0 ] || fails=$((fails+tfails))
w=$(bash "$G" --diagnostics files/fixture/warn-only.txt 2>&1); wrc=$?
e=$(bash "$G" --diagnostics files/fixture/error.txt 2>&1); erc=$?
c=$(bash "$G" --diagnostics files/fixture/clean.txt 2>&1); crc=$?
u=$(bash "$G" --diagnostics files/fixture/unclassified-error.txt 2>&1); urc=$?
printf '%s\n' "$w" "$e" "$c" "$u"
printf '%s\n' "$w" | grep -q '^WARN' && printf '%s\n' "$w" | grep -q '^WARNS 1 ' && ! printf '%s\n' "$w" | grep -q '^TEMIZ' && c1=0 || c1=1
chk adds-a-warning-only-run-is-not-temiz $c1 "a warning is reported and the run is not TEMIZ"
[ "$wrc" -eq 0 ] && c2=0 || c2=1
chk keeps-a-warning-is-not-a-failure $c2 "warnings alone do not fail the run"
[ "$erc" -ne 0 ] && printf '%s\n' "$e" | grep -q "error: cannot find 'colourSpace'" && c3=0 || c3=1
chk keeps-an-error-still-fails $c3 "an error is still reported and still fails the run"
[ "$urc" -ne 0 ] && printf '%s\n' "$u" | grep -q '^GATE unclassified-error ' && c4=0 || c4=1
chk keeps-an-unclassified-error-names-itself $c4 "an error with no location is GATE unclassified-error"
[ "$crc" -eq 0 ] && printf '%s\n' "$c" | grep -q '^TEMIZ ' && c5=0 || c5=1
chk keeps-a-silent-compiler-is-temiz $c5 "a run the compiler said nothing about is TEMIZ"
[ "$fails" -eq 0 ] || rc=1
while IFS="$(printf '\t')" read -r arm expect; do
    [ "$arm" = "arm" ] && continue
    A="files/fixture/$arm/typecheck-gate.sh"
    aw=$(bash "$A" --diagnostics files/fixture/warn-only.txt 2>&1); awrc=$?
    au=$(bash "$A" --diagnostics files/fixture/unclassified-error.txt 2>&1); aurc=$?
    af=0
    case "$expect" in
      adds-a-warning-only-run-is-not-temiz) { printf '%s\n' "$aw" | grep -q '^TEMIZ' || [ "$awrc" -ne 0 ]; } && af=1 ;;
      keeps-a-warning-is-not-a-failure) [ "$awrc" -ne 0 ] && af=1 ;;
      keeps-an-unclassified-error-names-itself) printf '%s\n' "$au" | grep -q '^GATE unclassified-error ' || af=1 ;;
    esac
    if [ "$af" -eq 1 ]; then
        echo "REVERSE $arm RED on its own check only ($expect), 1 of 5"
    else
        echo "REVERSE $arm did not isolate its own check ($expect)"
        rc=1
    fi
done < files/arms.tsv
echo "RECEIPT implement-typecheck-gate-temiz-means-the-compiler-said-nothing checks=5 fail=$fails"
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
