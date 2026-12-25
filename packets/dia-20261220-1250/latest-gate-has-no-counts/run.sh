#!/bin/bash
# latest-gate-has-no-counts: run both shipped gates on both shipped fixtures and read what the flag does.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check-gate-modes.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ' || true)
echo "RECEIPT latest-gate-has-no-counts checks=$checks fail=$fails"
# 2026-12-25: the previous line here was `[ "$rc" -eq 0 ] && exit 0`, so a checker that printed FAIL lines and
# returned 0 made this packet report success while its own receipt reported failures. The exit was corrected and the
# check was not touched, so a re-run of this packet can disagree with the return that sits beside it, and the return
# is the older record. checks= counts what ran, fail= counts what failed, and only a run with no failures is a pass.
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
