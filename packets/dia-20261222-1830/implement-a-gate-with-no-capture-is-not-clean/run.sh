#!/bin/bash
# implement-a-gate-with-no-capture-is-not-clean: the wrapper measures the shape capture green and each arm red on its own check.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
CARD=$(python3 - <<'PY'
import pathlib
print(pathlib.Path('SPEC.md').read_text(encoding='utf-8').splitlines()[0].lstrip('# ').strip())
PY
)
checks=0; fails=0
chk() { checks=$((checks+1)); if [ "$1" -eq 0 ]; then echo "PASS $2 $3"; else echo "FAIL $2 $3"; fails=$((fails+1)); fi; }
work=$(mktemp -d "${TMPDIR:-/tmp}/card.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT

# 1. the packet's own witness over its own gate: green, and the shape capture is the record of it.
bash files/witness.sh > "$work/witness.txt" 2>&1
w=$?
chk $w keeps-the-witness-is-green "gate=files/gate/swift-typecheck-gate.sh rc=$w $(tail -1 "$work/witness.txt")"
python3 files/check.py files/fixtures/capture-shape.txt > "$work/shape.log" 2>&1
c=$?
npass=$(grep -c '^CHECK .* PASS' "$work/shape.log" || true)
nfail=$(grep -c '^CHECK .* FAIL ' "$work/shape.log" || true)
chk $c keeps-the-shape-capture-is-green "capture=files/fixtures/capture-shape.txt rc=$c pass=$npass fail=$nfail"

# 2. each arm is a broken gate, and it must turn its own check red and no other.
while IFS="$(printf '\t')" read -r arm expect; do
    case "$arm" in ''|'#'*|arm) continue ;; esac
    bash files/witness.sh "files/arms/$arm/swift-typecheck-gate.sh" > "$work/$arm.txt" 2>&1
    got=$(grep 'result=FAIL' "$work/$arm.txt" | sed 's/^CHECK name=\([^ ]*\).*/\1/' | sort | tr '\n' ' ' | sed 's/ $//')
    if [ "$got" = "$expect" ]; then r=0; else r=1; fi
    chk $r "reverse-$arm-red-on-its-own-check-only" "expected=$expect got=${got:-none}"
done < files/arms.tsv

echo "RECEIPT $CARD wrapper_checks=$checks capture_expected=6 fail=$fails"
[ "$fails" -eq 0 ] && exit 0
exit 1
