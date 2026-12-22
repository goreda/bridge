#!/bin/bash
# implement-typecheck-gate-temiz-means-the-compiler-said-nothing: the four verdict transcripts are the acceptance; no diff and no product source are needed
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0; checks=0
chk() { checks=$((checks+1)); if [ "$1" -eq 0 ]; then echo "PASS $2 $3"; else echo "FAIL $2 $3"; fails=$((fails+1)); fi; }
python3 files/check.py files/fixtures/verdict-correct.txt > /tmp/implement-typecheck-gate-temiz-means-the-compiler-said-nothing.correct 2>&1
c=$?
npass=$(grep -c '^CHECK .* PASS' /tmp/implement-typecheck-gate-temiz-means-the-compiler-said-nothing.correct || true)
chk $c keeps-the-correct-transcript-is-green "rc=$c pass=$npass"
while IFS="$(printf '\t')" read -r arm expect; do
    [ "$arm" = "arm" ] && continue
    python3 files/check.py "files/fixtures/verdict-$arm.txt" > /tmp/implement-typecheck-gate-temiz-means-the-compiler-said-nothing.$arm 2>&1
    got=$(grep '^CHECK .* FAIL ' /tmp/implement-typecheck-gate-temiz-means-the-compiler-said-nothing.$arm | awk '{print $2}' | tr '\n' ' ')
    n=$(grep -c '^CHECK .* FAIL ' /tmp/implement-typecheck-gate-temiz-means-the-compiler-said-nothing.$arm || true)
    if [ "$n" -eq 1 ] && [ "$got" = "$expect " ]; then r=0; else r=1; fi
    chk $r "reverse-$arm-red-on-its-own-check-only" "expected=$expect got=$got"
done < files/arms.tsv
echo "RECEIPT implement-typecheck-gate-temiz-means-the-compiler-said-nothing checks=$checks fail=$fails"
[ "$fails" -eq 0 ] && exit 0
exit 1
