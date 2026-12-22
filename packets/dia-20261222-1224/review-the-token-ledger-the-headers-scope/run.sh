#!/bin/bash
# review-the-token-ledger-the-headers-scope: the acceptance measures a capture - the packet's own synthetic one when it is run bare, or the capture given
# as the first argument (a capture file, or a directory holding one capture this card reads). Each arm is that same
# capture with one field edited, so a capture and its red evidence are measured here.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
CARD=review-the-token-ledger-the-headers-scope
EVIDENCE=keeps-the-capture-carries-its-own-evidence
PATTERNS="token ledger"
fails=0; checks=0
chk() { checks=$((checks+1)); if [ "$1" -eq 0 ]; then echo "PASS $2 $3"; else echo "FAIL $2 $3"; fails=$((fails+1)); fi; }
work=$(mktemp -d "${TMPDIR:-/tmp}/$CARD.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT

mode=synthetic
src=files/fixtures/correct.txt
if [ "$#" -ge 1 ]; then
    mode=capture
    src=$1
    if [ -d "$src" ]; then
        pick=""
        for pat in $PATTERNS; do
            hits=$(find "$src" -maxdepth 1 -type f -iname "*$pat*" | sort)
            n=$(printf '%s' "$hits" | grep -c . || true)
            if [ "$n" -eq 1 ]; then pick=$hits; break; fi
            if [ "$n" -gt 1 ]; then
                echo "CAPTURE_AMBIGUOUS $src holds $n files matching '$pat':"
                printf '%s\n' "$hits"
                exit 2
            fi
        done
        if [ -z "$pick" ]; then
            hits=$(find "$src" -maxdepth 1 -type f | sort)
            n=$(printf '%s' "$hits" | grep -c . || true)
            if [ "$n" -eq 1 ]; then pick=$hits; fi
        fi
        if [ -z "$pick" ]; then
            echo "CAPTURE_UNPICKED $src holds no single capture this card reads (looked for: $PATTERNS)"
            find "$src" -maxdepth 1 -type f | sort | sed 's/^/  saw /'
            exit 2
        fi
        src=$pick
    fi
    if [ ! -f "$src" ]; then echo "CAPTURE_MISSING $src is not a file"; exit 2; fi
fi
digest=$(python3 -c 'import hashlib,sys;print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$src") || exit 2

python3 files/check.py "$src" > "$work/base.log" 2>&1
c=$?
nfail=$(grep -c '^CHECK .* FAIL ' "$work/base.log" || true)
npass=$(grep -c '^CHECK .* PASS' "$work/base.log" || true)
base_fails=$(grep '^CHECK .* FAIL ' "$work/base.log" | awk '{print $2}' | sort | tr '\n' ' ' | sed 's/ $//')
# The positive control: the table's own route reserved -> release -> commit must be green, so a capture that reaches a state
# by a route the table allows is not refused by the refusal rule.
python3 files/check.py files/fixtures/control.txt > "$work/control.log" 2>&1
cc=$?
chk $cc keeps-the-control-route-is-green "mode=synthetic capture=files/fixtures/control.txt rc=$cc fail=$(grep -c '^CHECK .* FAIL ' "$work/control.log" || true)"
chk $c keeps-the-correct-capture-is-green "mode=$mode capture=$src sha256=$digest rc=$c pass=$npass fail=$nfail"
case " $base_fails " in *" $EVIDENCE "*) incomplete=1 ;; *) incomplete=0 ;; esac

# The scope sentence is text, not a capture field, so its gate is measured on a copy of this packet with the sentence taken
# out: the rule that names the scope has to go red there, and nothing else may move.
mkdir -p "$work/noscope/files"
cp files/check.py "$work/noscope/files/check.py"
python3 - "$work/noscope/SPEC.md" <<'PY'
import pathlib
import sys
src = pathlib.Path('SPEC.md').read_text(encoding='utf-8')
gone = src.replace('The EVIDENCE header is metadata, not a call row: the rule does not read it.', '')
if gone == src:
    sys.exit(3)
pathlib.Path(sys.argv[1]).write_text(gone, encoding='utf-8')
PY
if [ $? -ne 0 ]; then
    chk 1 keeps-the-scope-sentence-is-measured "the scope sentence was not found in SPEC.md, so its gate could not be measured"
else
    python3 "$work/noscope/files/check.py" files/fixtures/correct.txt > "$work/noscope.log" 2>&1
    got=$(grep '^CHECK .* FAIL ' "$work/noscope.log" | awk '{print $2}' | sort | tr '\n' ' ' | sed 's/ $//')
    if [ "$got" = "keeps-the-scope-sentence-names-the-header" ]; then r=0; else r=1; fi
    chk $r keeps-the-scope-sentence-is-measured "expected=keeps-the-scope-sentence-names-the-header got=$got"
fi

while IFS="$(printf '\t')" read -r arm expect; do
    case "$arm" in ''|'#'*|arm) continue ;; esac
    if [ "$mode" = capture ]; then
        if [ "$incomplete" -eq 1 ]; then
            chk 1 "reverse-$arm-red-on-its-own-check-only" "expected=$expect got=the capture carries no evidence row, so no arm can be measured on it"
            continue
        fi
        python3 files/mutate.py "$arm" "$src" > "$work/$arm.txt" 2> "$work/$arm.err"
        m=$?
        if [ "$m" -ne 0 ]; then
            chk 1 "reverse-$arm-red-on-its-own-check-only" "expected=$expect got=$(head -1 "$work/$arm.err")"
            continue
        fi
        armfile="$work/$arm.txt"
    else
        armfile="files/fixtures/$arm.txt"
    fi
    python3 files/check.py "$armfile" > "$work/$arm.log" 2>&1
    got=$(grep '^CHECK .* FAIL ' "$work/$arm.log" | awk '{print $2}' | sort | tr '\n' ' ' | sed 's/ $//')
    n=$(grep -c '^CHECK .* FAIL ' "$work/$arm.log" || true)
    total=$(grep -c '^CHECK ' "$work/$arm.log" || true)
    if [ "$expect" = all ]; then
        if [ "$total" -gt 0 ] && [ "$n" -eq "$total" ]; then r=0; else r=1; fi
        chk $r "reverse-$arm-red-on-its-own-check-only" "expected=every-check-red got=$n red of $total"
    elif printf '%s\n' $base_fails | grep -qx "$expect"; then
        chk 1 "reverse-$arm-red-on-its-own-check-only" "expected=$expect got=the capture is already red on that check, so this arm cannot isolate it"
    else
        want=$( { printf '%s\n' $base_fails; printf '%s\n' "$expect"; } | grep -v '^$' | sort -u | tr '\n' ' ' | sed 's/ $//')
        if [ "$got" = "$want" ]; then r=0; else r=1; fi
        chk $r "reverse-$arm-red-on-its-own-check-only" "expected=$want got=$got"
    fi
done < files/arms.tsv
echo "RECEIPT $CARD checks=$checks fail=$fails mode=$mode capture=$src sha256=$digest"
[ "$fails" -eq 0 ] && exit 0
exit 1
