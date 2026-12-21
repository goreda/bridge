#!/bin/bash
# implement-swift-typecheck-gate-says-clean-only-when-the-compiler-is: CLEAN only when the compiler said nothing
set -uo pipefail
cd "$(dirname "$0")" || exit 1
rc=0
out=$(bash files/gate/swift-typecheck-gate.sh files/fixture/scope-error.swift files/fixture/clean.swift 2>&1); orc=$?
diag=$(bash files/gate/swift-typecheck-gate.sh --diagnostics files/fixture/timeout-diagnostics.txt 2>&1); drc=$?
uncl=$(bash files/gate/swift-typecheck-gate.sh --diagnostics files/fixture/unclassified-diagnostics.txt 2>&1); urc=$?
printf '%s\n' "$out" "$diag" "$uncl"
fails=0
chk() { if [ "$2" -eq 0 ]; then echo "PASS $1 $3"; else echo "FAIL $1 $3"; fails=$((fails+1)); fi; }
printf '%s\n' "$out" | grep -q 'scope-error.swift:2:12: error: cannot find' && c1=0 || c1=1
chk adds-reports-line-and-column $c1 "the out-of-scope case is reported at :2:12"
[ "$orc" -ne 0 ] && printf '%s\n' "$out" | grep -q '^TEMIZ files/fixture/clean.swift' && c2=0 || c2=1
chk adds-says-clean-only-when-the-compiler-is-silent $c2 "clean.swift is TEMIZ and the run exits non-zero"
[ "$drc" -ne 0 ] && printf '%s\n' "$diag" | grep -q 'unable to type-check this expression in reasonable time' && c3=0 || c3=1
chk adds-classifies-a-recorded-timeout-as-an-error $c3 "the recorded build failure is an error, not CLEAN"
[ "$urc" -ne 0 ] && ! printf '%s\n' "$uncl" | grep -q '^TEMIZ' && c4=0 || c4=1
chk keeps-a-failure-is-never-temiz $c4 "an unclassified compiler failure is not CLEAN"
python3 files/check.py | sed 's/^/TEXT /'
tfails=$(python3 files/check.py | grep -c '^CHECK .* FAIL ')
tpass=$(python3 files/check.py | grep -c '^CHECK .* PASS')
[ "$tfails" -eq 0 ] || fails=$((fails+tfails))
adds=3
[ "$fails" -eq 0 ] || rc=1
while IFS="$(printf '\t')" read -r arm expect; do
    [ "$arm" = "arm" ] && continue
    a=$(bash "files/fixture/$arm/swift-typecheck-gate.sh" files/fixture/scope-error.swift files/fixture/clean.swift 2>&1)
    ad=$(bash "files/fixture/$arm/swift-typecheck-gate.sh" --diagnostics files/fixture/timeout-diagnostics.txt 2>&1)
    au=$(bash "files/fixture/$arm/swift-typecheck-gate.sh" --diagnostics files/fixture/unclassified-diagnostics.txt 2>&1)
    afails=0
    case "$expect" in
      adds-reports-line-and-column) printf '%s\n' "$a" | grep -q 'scope-error.swift:2:12: error:' || afails=$((afails+1)) ;;
      adds-classifies-a-recorded-timeout-as-an-error) printf '%s\n' "$ad" | grep -q 'unable to type-check' || afails=$((afails+1)) ;;
      keeps-a-failure-is-never-temiz) printf '%s\n' "$au" | grep -q '^TEMIZ' && afails=$((afails+1)) ;;
    esac
    if [ "$afails" -eq 1 ]; then
        echo "REVERSE $arm RED on its own diagnosis only ($expect), 1 of 4"
    else
        echo "REVERSE $arm did not isolate its own diagnosis ($expect, $afails failed)"
        rc=1
    fi
done < files/arms.tsv
echo "RECEIPT implement-swift-typecheck-gate-says-clean-only-when-the-compiler-is checks=$((4 + tpass)) fail=$fails"
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
