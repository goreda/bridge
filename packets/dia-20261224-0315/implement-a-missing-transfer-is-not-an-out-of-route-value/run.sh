#!/bin/bash
# The acceptance measures this card's own text first (withheld base, no product coordinate anywhere
# in the packet, the claim fields, no product source, a pins row with no base), then the shape capture
# green and each arm red on its own check alone; given a capture as the first argument, it measures
# that capture instead of the synthetic one.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
CARD=$(python3 - <<'PY'
import pathlib
print(pathlib.Path('SPEC.md').read_text(encoding='utf-8').splitlines()[0].lstrip('# ').strip())
PY
)
fails=0; checks=0
chk() { checks=$((checks+1)); msg="$2 $3"; msg=$(printf '%s' "$msg" | sed 's/[[:space:]]*$//'); if [ "$1" -eq 0 ]; then echo "PASS $msg"; else echo "FAIL $msg"; fails=$((fails+1)); fi; }
work=$(mktemp -d "${TMPDIR:-/tmp}/card.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT

# 1. this packet's own text
python3 files/check_packet.py > "$work/packet.log" 2>&1
pc=$?
while IFS= read -r line; do
    case "$line" in
        *" PASS") chk 0 "${line% PASS}" "" ;;
        *" FAIL"*) chk 1 "${line% FAIL*}" "FAIL${line#* FAIL}" ;;
        COORD_SCAN*) echo "$line" ;;
    esac
done < "$work/packet.log"
[ "$pc" -ne 0 ] && [ "$fails" -eq 0 ] && chk 1 packet-checks-exit "rc=$pc"

# 2. the shape capture
mode=synthetic
src=files/fixtures/capture-shape.txt
if [ "$#" -ge 1 ]; then
    mode=capture
    src=$1
    if [ -d "$src" ]; then
        hits=$(find "$src" -maxdepth 1 -type f -iname '*capture*' | sort)
        n=$(printf '%s' "$hits" | grep -c . || true)
        if [ "$n" -ne 1 ]; then echo "CAPTURE_UNPICKED $src holds $n files this card reads as a capture"; exit 2; fi
        src=$hits
    fi
    [ -f "$src" ] || { echo "CAPTURE_MISSING $src is not a file"; exit 2; }
    python3 files/check.py "$src" > "$work/base.log" 2>&1
    c=$?
    npass=$(grep -c '^CHECK .* PASS' "$work/base.log" || true)
    nfail=$(grep -c '^CHECK .* FAIL ' "$work/base.log" || true)
    chk $c keeps-the-given-capture-is-green "mode=$mode capture=$src rc=$c pass=$npass fail=$nfail"
    src=files/fixtures/capture-shape.txt
else
    python3 files/check.py "$src" > "$work/base.log" 2>&1
    c=$?
    npass=$(grep -c '^CHECK .* PASS' "$work/base.log" || true)
    nfail=$(grep -c '^CHECK .* FAIL ' "$work/base.log" || true)
    chk $c keeps-the-shape-capture-is-green "capture=$src rc=$c pass=$npass fail=$nfail"
fi

# 3. one arm at a time
while IFS="$(printf '\t')" read -r arm breaks; do
    case "$arm" in ''|'#'*|arm) continue ;; esac
    python3 files/mutate.py "$arm" "$src" > "$work/$arm.txt" 2> "$work/$arm.err"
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
CAPTURE_N=$(sed -n 's/^EVIDENCE n=//p' files/fixtures/capture-shape.txt | head -1)
echo "RECEIPT $CARD wrapper_checks=$checks capture_expected=${CAPTURE_N:-unknown} fail=$fails mode=$mode"
[ "$fails" -eq 0 ] && exit 0
exit 1
