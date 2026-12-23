#!/bin/bash
# the acceptance measures the shape capture green and each arm red on its own check alone; given a capture as the
# first argument, it measures that capture instead.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
CARD=$(python3 - <<'PY'
import pathlib
print(pathlib.Path('SPEC.md').read_text(encoding='utf-8').splitlines()[0].lstrip('# ').strip())
PY
)
fails=0; checks=0
chk() { checks=$((checks+1)); if [ "$1" -eq 0 ]; then echo "PASS $2 $3"; else echo "FAIL $2 $3"; fails=$((fails+1)); fi; }
work=$(mktemp -d "${TMPDIR:-/tmp}/card.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT
digest_of() { python3 -c 'import hashlib,sys;print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$1"; }

mode=synthetic
src=files/fixtures/capture-shape.txt
if [ "$#" -ge 1 ]; then
    mode=capture
    src=$1
    [ -f "$src" ] || { echo "CAPTURE_MISSING $src is not a file"; exit 2; }
    python3 files/check.py "$src" > "$work/base.log" 2>&1
    c=$?
    npass=$(grep -c '^CHECK .* PASS' "$work/base.log" || true)
    nfail=$(grep -c '^CHECK .* FAIL ' "$work/base.log" || true)
    chk $c keeps-the-given-capture-is-green "mode=$mode capture=$src sha256=$(digest_of "$src") rc=$c pass=$npass fail=$nfail"
    src=files/fixtures/capture-shape.txt
else
    python3 files/check.py "$src" > "$work/base.log" 2>&1
    c=$?
    npass=$(grep -c '^CHECK .* PASS' "$work/base.log" || true)
    chk $c synthetic-capture-is-green "mode=$mode capture=$src rc=$c pass=$npass"
fi

while IFS=$'\t' read -r arm name desc; do
    [ -z "${arm:-}" ] && continue
    python3 files/mutate.py "$arm" "$src" > "$work/$arm.txt" 2>"$work/$arm.err"
    if [ $? -ne 0 ]; then chk 1 "$name" "mutate failed: $(cat "$work/$arm.err")"; continue; fi
    python3 files/check.py "$work/$arm.txt" > "$work/$arm.log" 2>&1
    c=$?
    nfail=$(grep -c '^CHECK .* FAIL ' "$work/$arm.log" || true)
    if [ "$c" -ne 0 ] && [ "$nfail" -eq 1 ] && grep -q "^CHECK $name FAIL" "$work/$arm.log"; then
        chk 0 "$name" "arm=$arm refuses alone ($desc)"
    else
        chk 1 "$name" "arm=$arm rc=$c failing=$nfail expected-only-this-check"
    fi
done < files/arms.tsv

{
    echo "RECEIPT $CARD wrapper_checks=$checks capture_expected=6 fail=$fails mode=$mode"
    echo "this packet measures the SHAPE of a return; the product's behaviour is the return's claim"
} > files/receipt.txt
cat files/receipt.txt
[ "$fails" -eq 0 ]
