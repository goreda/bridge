#!/bin/bash
# The packet's own measurement: the shape of a return, and each arm refusing alone.
set -u
cd "$(dirname "$0")" || exit 1
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fail=0
checks=0
chk() { checks=$((checks+1)); if [ "$1" -ne 0 ]; then echo "FAIL $2 $3"; fail=$((fail+1)); else echo "PASS $2 $3"; fi; }

python3 files/check.py files/fixtures/capture-shape.txt > "$work/base.log" 2>&1
chk $? "keeps-the-correct-lines-are-green" "rc=$?"
nfail=$(grep -c '^CHECK .* FAIL ' "$work/base.log" || true)
chk "$([ "$nfail" -eq 0 ] && echo 0 || echo 1)" "keeps-the-correct-lines-are-green" "failing=$nfail"

while IFS=$'\t' read -r arm name desc; do
    [ -z "${arm:-}" ] && continue
    python3 files/mutate.py "$arm" files/fixtures/capture-shape.txt > "$work/$arm.txt" 2>"$work/$arm.err"
    python3 files/check.py "$work/$arm.txt" > "$work/$arm.log" 2>&1
    c=$?
    nf=$(grep -c '^CHECK .* FAIL ' "$work/$arm.log" || true)
    if [ "$c" -ne 0 ] && [ "$nf" -eq 1 ] && grep -q "^CHECK $name FAIL" "$work/$arm.log"; then
        chk 0 "$name" "arm=$arm refuses alone ($desc)"
    else
        chk 1 "$name" "arm=$arm rc=$c failing=$nf expected-only-this-check"
    fi
done < files/arms.tsv

{
  echo "RECEIPT implement-seek-leg-does-not-mute-on-a-teardown-nil wrapper_checks=$checks fail=$fail mode=synthetic"
  echo "this packet measures the SHAPE of a return; the product's behaviour is the return's claim"
} > files/receipt.txt
echo "RECEIPT implement-seek-leg-does-not-mute-on-a-teardown-nil wrapper_checks=$checks fail=$fail mode=synthetic"
[ "$fail" -eq 0 ] || exit 1
