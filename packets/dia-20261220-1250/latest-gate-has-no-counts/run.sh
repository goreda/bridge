#!/bin/bash
# latest-gate-has-no-counts: run both shipped gates on both shipped fixtures and read what the flag does.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check-gate-modes.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ' || true)
echo "RECEIPT latest-gate-has-no-counts checks=$checks fail=$fails"
# The exit follows the receipt as well as the checker: a receipt that reports failures and returns success is worse
# than no receipt, because the caller reads the exit code and not the line (main, 2026-12-25). checks= is a count of
# what ran, fail= is a count of what failed, and only a run with no failures is a pass.
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
