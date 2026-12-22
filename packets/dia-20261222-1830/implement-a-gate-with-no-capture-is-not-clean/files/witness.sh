#!/bin/bash
# The witness: run the gate over six situations and say, per situation, whether the answer is the one the card demands.
# usage: witness.sh [path to the gate script]   (default files/gate/swift-typecheck-gate.sh)
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
G=${1:-files/gate/swift-typecheck-gate.sh}
fails=0
passes=0
check() {
    if [ "$2" -eq 0 ]; then passes=$((passes+1)); echo "CHECK name=$1 result=PASS"
    else fails=$((fails+1)); echo "CHECK name=$1 result=FAIL $3"; fi
}
no_temiz() { ! printf '%s\n' "$1" | grep -q '^TEMIZ'; }
has() { printf '%s\n' "$1" | grep -q "$2"; }

# 1. a capture that does not exist is not silence.
out=$(bash "$G" --diagnostics files/fixture/absent.txt 2>&1); rc=$?
check no-capture-when-the-file-is-absent "$([ $rc -ne 0 ] && has "$out" 'GATE no-capture' && no_temiz "$out" && echo 0 || echo 1)" "rc=$rc out=$(printf '%s' "$out" | head -1)"

# 2. a path that exists but is not a file is not silence either.
out=$(bash "$G" --diagnostics files/fixture 2>&1); rc=$?
check no-capture-when-the-path-is-a-directory "$([ $rc -ne 0 ] && has "$out" 'GATE no-capture' && no_temiz "$out" && echo 0 || echo 1)" "rc=$rc out=$(printf '%s' "$out" | head -1)"

# 3. an empty capture that exists IS silence, and silence is CLEAN.
out=$(bash "$G" --diagnostics files/fixture/empty.txt 2>&1); rc=$?
check an-empty-capture-is-clean "$([ $rc -eq 0 ] && has "$out" '^TEMIZ' && echo 0 || echo 1)" "rc=$rc out=$(printf '%s' "$out" | head -1)"

# 4. a capture carrying a real diagnostic is reported at its line, not as CLEAN.
out=$(bash "$G" --diagnostics files/fixture/error.txt 2>&1); rc=$?
check a-diagnostic-is-reported-at-its-line "$([ $rc -ne 0 ] && has "$out" ':12:9: error:' && no_temiz "$out" && echo 0 || echo 1)" "rc=$rc out=$(printf '%s' "$out" | head -1)"

# 5. a capture carrying an error the gate cannot classify is still an error, never CLEAN.
out=$(bash "$G" --diagnostics files/fixture/unclassified.txt 2>&1); rc=$?
check an-unclassified-error-is-not-clean "$([ $rc -ne 0 ] && has "$out" 'GATE unclassified-error' && no_temiz "$out" && echo 0 || echo 1)" "rc=$rc out=$(printf '%s' "$out" | head -1)"

# 6. a compiler that is not there has said nothing, which is not CLEAN.
out=$(SWIFTC=/nonexistent/swiftc bash "$G" files/fixture/clean.swift 2>&1); rc=$?
check no-compiler-is-not-clean "$([ $rc -ne 0 ] && has "$out" 'GATE no-compiler' && no_temiz "$out" && echo 0 || echo 1)" "rc=$rc out=$(printf '%s' "$out" | head -1)"

echo "EVIDENCE n=$((passes+fails))"
echo "CLAIM existing-api=unchanged additions=GATE-no-capture,GATE-no-compiler"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$passes"; else echo "CHECKS_FAILED pass=$passes fail=$fails"; fi
exit $([ "$fails" -eq 0 ] && echo 0 || echo 1)
