#!/bin/bash
# review-the-malformed-fact-precheck: the acceptance measures the shape fixture green, the unfilled template red on its three
# content rules, and each arm red on its own check alone. Given a verdict as the first argument, it measures that verdict.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
CARD=review-the-malformed-fact-precheck
fails=0; checks=0
chk() { checks=$((checks+1)); if [ "$1" -eq 0 ]; then echo "PASS $2 $3"; else echo "FAIL $2 $3"; fails=$((fails+1)); fi; }
work=$(mktemp -d "${TMPDIR:-/tmp}/$CARD.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT

digest_of() { python3 -c 'import hashlib,sys;print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$1"; }

mode=synthetic
if [ "$#" -ge 1 ]; then
    mode=capture
    src=$1
    if [ -d "$src" ]; then
        hits=$(find "$src" -maxdepth 1 -type f -iname '*verdict*' | sort)
        n=$(printf '%s' "$hits" | grep -c . || true)
        if [ "$n" -ne 1 ]; then
            echo "CAPTURE_UNPICKED $src holds $n files this card reads as a verdict"
            find "$src" -maxdepth 1 -type f | sort | sed 's/^/  saw /'
            exit 2
        fi
        src=$hits
    fi
    if [ ! -f "$src" ]; then echo "CAPTURE_MISSING $src is not a file"; exit 2; fi
    python3 files/check.py "$src" > "$work/base.log" 2>&1
    c=$?
    npass=$(grep -c '^CHECK .* PASS' "$work/base.log" || true)
    nfail=$(grep -c '^CHECK .* FAIL ' "$work/base.log" || true)
    chk $c keeps-the-given-verdict-is-well-formed "mode=$mode verdict=$src sha256=$(digest_of "$src") rc=$c pass=$npass fail=$nfail"
else
    python3 files/check.py files/fixtures/verdict-shape.txt > "$work/shape.log" 2>&1
    c=$?
    npass=$(grep -c '^CHECK .* PASS' "$work/shape.log" || true)
    nfail=$(grep -c '^CHECK .* FAIL ' "$work/shape.log" || true)
    chk $c keeps-the-shape-fixture-is-green "verdict=files/fixtures/verdict-shape.txt sha256=$(digest_of files/fixtures/verdict-shape.txt) rc=$c pass=$npass fail=$nfail"
    python3 files/check.py files/verdict-template.txt > "$work/template.log" 2>&1
    got=$(grep '^CHECK .* FAIL ' "$work/template.log" | awk '{print $2}' | sort | tr '\n' ' ' | sed 's/ $//')
    want="keeps-each-answer-carries-its-note keeps-each-answer-is-one-of-the-three-words keeps-each-answer-names-what-it-is-about"
    if [ "$got" = "$want" ]; then r=0; else r=1; fi
    chk $r keeps-the-unfilled-template-is-not-a-verdict "expected=$want got=$got"
fi

while IFS="$(printf '\t')" read -r arm breaks; do
    case "$arm" in ''|'#'*|arm) continue ;; esac
    python3 files/mutate.py "$arm" files/fixtures/verdict-shape.txt > "$work/$arm.txt" 2> "$work/$arm.err"
    m=$?
    if [ "$m" -ne 0 ]; then
        chk 1 "reverse-$arm-red-on-its-own-check-only" "expected=$breaks got=$(head -1 "$work/$arm.err")"
        continue
    fi
    python3 files/check.py "$work/$arm.txt" > "$work/$arm.log" 2>&1
    got=$(grep '^CHECK .* FAIL ' "$work/$arm.log" | awk '{print $2}' | sort | tr '\n' ' ' | sed 's/ $//')
    if [ "$got" = "$breaks" ]; then r=0; else r=1; fi
    chk $r "reverse-$arm-red-on-its-own-check-only" "expected=$breaks got=$got"
done < files/arms.tsv
echo "RECEIPT $CARD checks=$checks fail=$fails mode=$mode"
[ "$fails" -eq 0 ] && exit 0
exit 1
