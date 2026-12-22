#!/bin/bash
# implement-the-admission-table-refuses-malformed-facts: the acceptance measures the card's two captures - the baseline in its phase and the target in its phase - and
# each arm as one edit against a packet-shaped copy. Given a capture as the first argument, it measures that capture in the
# phase the capture itself names, and the arms are applied to that capture.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
CARD=implement-the-admission-table-refuses-malformed-facts
EVIDENCE=keeps-the-capture-carries-its-own-evidence
PATTERNS="admission table"
fails=0; checks=0
chk() { checks=$((checks+1)); if [ "$1" -eq 0 ]; then echo "PASS $2 $3"; else echo "FAIL $2 $3"; fails=$((fails+1)); fi; }
work=$(mktemp -d "${TMPDIR:-/tmp}/$CARD.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT

mode=synthetic
given=""
if [ "$#" -ge 1 ]; then
    mode=capture
    given=$1
    if [ -d "$given" ]; then
        pick=""
        for pat in $PATTERNS; do
            hits=$(find "$given" -maxdepth 1 -type f -iname "*$pat*" | sort)
            n=$(printf '%s' "$hits" | grep -c . || true)
            if [ "$n" -eq 1 ]; then pick=$hits; break; fi
            if [ "$n" -gt 1 ]; then
                echo "CAPTURE_AMBIGUOUS $given holds $n files matching '$pat':"
                printf '%s\n' "$hits"
                exit 2
            fi
        done
        if [ -z "$pick" ]; then
            hits=$(find "$given" -maxdepth 1 -type f | sort)
            n=$(printf '%s' "$hits" | grep -c . || true)
            if [ "$n" -eq 1 ]; then pick=$hits; fi
        fi
        if [ -z "$pick" ]; then
            echo "CAPTURE_UNPICKED $given holds no single capture this card reads (looked for: $PATTERNS)"
            find "$given" -maxdepth 1 -type f | sort | sed 's/^/  saw /'
            exit 2
        fi
        given=$pick
    fi
    if [ ! -f "$given" ]; then echo "CAPTURE_MISSING $given is not a file"; exit 2; fi
fi

digest_of() { python3 -c 'import hashlib,sys;print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$1"; }

if [ "$mode" = synthetic ]; then
    for pair in before:keeps-the-baseline-capture-is-green-in-its-phase after:keeps-the-target-capture-is-green-in-its-phase; do
        name=${pair%%:*}; label=${pair##*:}
        src=files/fixtures/$name.txt
        python3 files/check.py "$src" > "$work/$name.log" 2>&1
        c=$?
        npass=$(grep -c '^CHECK .* PASS' "$work/$name.log" || true)
        nfail=$(grep -c '^CHECK .* FAIL ' "$work/$name.log" || true)
        chk $c "$label" "capture=$src sha256=$(digest_of "$src") rc=$c pass=$npass fail=$nfail"
    done
    src=files/fixtures/after.txt
else
    src=$given
    python3 files/check.py "$src" > "$work/base.log" 2>&1
    c=$?
    npass=$(grep -c '^CHECK .* PASS' "$work/base.log" || true)
    nfail=$(grep -c '^CHECK .* FAIL ' "$work/base.log" || true)
    base_fails=$(grep '^CHECK .* FAIL ' "$work/base.log" | awk '{print $2}' | sort | tr '\n' ' ' | sed 's/ $//')
    chk $c keeps-the-given-capture-is-green "mode=$mode capture=$src sha256=$(digest_of "$src") rc=$c pass=$npass fail=$nfail"
    case " $base_fails " in *" $EVIDENCE "*) incomplete=1 ;; *) incomplete=0 ;; esac
fi

while IFS="$(printf '\t')" read -r arm breaks where; do
    case "$arm" in ''|'#'*|arm) continue ;; esac
    if [ "$mode" = capture ] && [ "$where" = capture ] && [ "$incomplete" = 1 ]; then
        chk 1 "reverse-$arm-red-on-its-own-check-only" "expected=$breaks got=the capture carries no evidence row, so no arm can be measured on it"
        continue
    fi
    rm -rf "$work/$arm.dir"
    cap=$(python3 files/mutate.py "$arm" . "$work/$arm.dir" "$src" 2> "$work/$arm.err")
    m=$?
    if [ "$m" -ne 0 ] || [ -z "$cap" ]; then
        chk 1 "reverse-$arm-red-on-its-own-check-only" "expected=$breaks got=$(head -1 "$work/$arm.err")"
        continue
    fi
    python3 "$work/$arm.dir/files/check.py" "$cap" > "$work/$arm.log" 2>&1
    got=$(grep '^CHECK .* FAIL ' "$work/$arm.log" | awk '{print $2}' | sort | tr '\n' ' ' | sed 's/ $//')
    n=$(grep -c '^CHECK .* FAIL ' "$work/$arm.log" || true)
    total=$(grep -c '^CHECK ' "$work/$arm.log" || true)
    if [ "$breaks" = all ]; then
        if [ "$total" -gt 0 ] && [ "$n" -eq "$total" ]; then r=0; else r=1; fi
        chk $r "reverse-$arm-red-on-its-own-check-only" "expected=every-check-red got=$n red of $total"
    elif [ "$mode" = capture ] && printf '%s\n' ${base_fails:-} | grep -qx "$breaks"; then
        chk 1 "reverse-$arm-red-on-its-own-check-only" "expected=$breaks got=the capture is already red on that check, so this arm cannot isolate it"
    else
        if [ "$got" = "$breaks" ]; then r=0; else r=1; fi
        chk $r "reverse-$arm-red-on-its-own-check-only" "expected=$breaks got=$got"
    fi
done < files/arms.tsv
echo "RECEIPT $CARD checks=$checks fail=$fails mode=$mode"
[ "$fails" -eq 0 ] && exit 0
exit 1
