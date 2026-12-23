#!/usr/bin/env bash
# Run before a push that touches a ledger, queue or rules file.
#
# Why this exists: tools/check-bridge-privacy.py already had a MESSAGE_ID class, a negative test, and a rule saying a
# hit is a stop - and it was wired only into tools/mirror-return.sh, which guards incoming returns. Nothing ran it on
# the path that writes RETURNS-*, QUEUE-*, docs/DISPATCH.tsv or DESK-RULES.md, so four passes over one paragraph
# looked at rows and never at the tree, and the owner's private message identifier reached a public file.
#
# A rule in a file is not a check that runs. This is the check that runs.
set +e +u +o pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root" || exit 2

touched=$(git diff --name-only origin/main...HEAD 2>/dev/null; git diff --name-only 2>/dev/null)
guard=$(printf '%s\n' "$touched" | grep -E '^(RETURNS-[A-Z0-9]+\.md|QUEUE-[A-Z0-9]+\.md|docs/DISPATCH\.tsv|docs/bridge/DESK-RULES\.md)$' | sort -u)
if [ -z "$guard" ]; then
    echo "PREPUSH_SKIP no ledger, queue or rules file in this push"
    exit 0
fi
echo "PREPUSH ledger/queue/rules push touches:"
printf '  %s\n' $guard
python3 tools/check-bridge-privacy.py || { echo "PREPUSH_REFUSED check-bridge-privacy.py found a hit; a hit is a stop"; exit 1; }
echo "PREPUSH_OK"
