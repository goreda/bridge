#!/bin/bash
# implement-overlay-trace-names-fractional-and-two-edge-overflow: the seven synthetic lines are the acceptance; no diff and no product source are needed
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0; checks=0
chk() { checks=$((checks+1)); if [ "$1" -eq 0 ]; then echo "PASS $2 $3"; else echo "FAIL $2 $3"; fails=$((fails+1)); fi; }
python3 files/check.py files/fixture/expected.txt > /tmp/implement-overlay-trace-names-fractional-and-two-edge-overflow.correct 2>&1
c=$?
npass=$(grep -c '^CHECK .* PASS' /tmp/implement-overlay-trace-names-fractional-and-two-edge-overflow.correct || true)
chk $c keeps-the-correct-lines-are-green "rc=$c pass=$npass"
while IFS="$(printf '\t')" read -r arm expect; do
    [ "$arm" = "arm" ] && continue
    python3 files/check.py "files/fixture/expected-$arm.txt" > /tmp/implement-overlay-trace-names-fractional-and-two-edge-overflow.$arm 2>&1
    got=$(grep '^CHECK .* FAIL ' /tmp/implement-overlay-trace-names-fractional-and-two-edge-overflow.$arm | awk '{print $2}' | tr '\n' ' ')
    n=$(grep -c '^CHECK .* FAIL ' /tmp/implement-overlay-trace-names-fractional-and-two-edge-overflow.$arm || true)
    if [ "$n" -eq 1 ] && [ "$got" = "$expect " ]; then r=0; else r=1; fi
    chk $r "reverse-$arm-red-on-its-own-check-only" "expected=$expect got=$got"
done < files/arms.tsv
python3 files/check.py files/fixture/expected-empty.txt > /tmp/implement-overlay-trace-names-fractional-and-two-edge-overflow.empty 2>&1
ec=$?
nred=$(grep -c '^CHECK .* FAIL ' /tmp/implement-overlay-trace-names-fractional-and-two-edge-overflow.empty || true)
ntot=$(grep -c '^CHECK ' /tmp/implement-overlay-trace-names-fractional-and-two-edge-overflow.empty || true)
if [ "$ec" -ne 0 ] && [ "$nred" -eq "$ntot" ] && [ "$ntot" -gt 0 ]; then r=0; else r=1; fi
chk $r "keeps-an-empty-transcript-is-red-on-every-check" "rc=$ec red=$nred of $ntot"
# The receipt records the run itself and nothing about this packet's own bytes: a packet that hashed itself would
# change the digest it wrote (main, 2026-12-22 08:18). What it carries: the command, the sha256 of every input the
# checker read, the environment, the full output and the rc. The authoritative rig evidence is a separate artifact,
# and this receipt names it instead of standing in for it.
sha() { python3 -c 'import hashlib,sys;print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$1"; }
echo "RECEIPT-ENV command \$ bash run.sh"
echo "RECEIPT-ENV env python $(python3 -c 'import platform;print(platform.python_version())')"
gitver=$(git --version 2>/dev/null | awk '{print $3}' || true)
echo "RECEIPT-ENV env git ${gitver:-absent}"
# The worktree line reads the inputs this run measured, not the bookkeeping written after it: files/receipt.txt and
# MANIFEST.tsv are excluded, so a re-run of the same image records the same environment instead of reporting itself as
# a change. Neither is an input the checker reads.
dirty=clean
if [ -n "$(git -C . status --porcelain -- . ':(exclude)files/receipt.txt' ':(exclude)MANIFEST.tsv' 2>/dev/null | head -1)" ]; then dirty=dirty; fi
echo "RECEIPT-ENV env worktree ${dirty}"
# The input list is read out of the checker, not typed here: `check.py --inputs <capture>` prints every file the
# checker reads for that capture, in its read order, and this lists them in the order this wrapper reads them. A file
# the checker gains therefore cannot go missing from the receipt (main, 2026-12-22 08:21: rects.tsv was missing).
inputs=$( {
    echo files/check.py
    echo files/arms.tsv
    python3 files/check.py --inputs files/fixture/expected.txt
    while IFS="$(printf '\t')" read -r arm _rest; do
        case "$arm" in ''|'#'*|arm) continue ;; esac
        python3 files/check.py --inputs "files/fixture/expected-$arm.txt"
    done < files/arms.tsv
    python3 files/check.py --inputs files/fixture/expected-empty.txt
} | awk 'NF && !seen[$0]++' )
for f in $inputs; do
    [ -f "$f" ] || continue
    echo "RECEIPT-ENV input $f $(sha "$f")"
done
echo "RECEIPT-ENV evidence: rig-transcript, a separate artifact, not in this packet, carrying the tested pin, the MANIFEST, the archive sha256, the input sha256s, the command, the environment, the full output and the rc"
echo "RECEIPT implement-overlay-trace-names-fractional-and-two-edge-overflow checks=$checks fail=$fails"
[ "$fails" -eq 0 ] && exit 0
exit 1
