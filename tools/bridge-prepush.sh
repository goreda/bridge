#!/usr/bin/env bash
# Run before a push that touches a ledger, queue or rules file.
# The guard covers the two croupier ledgers as well: a placement push writes docs/CROUPIER.tsv and
# docs/feed/placed.tsv, and leaving them out made a ledger push skip the privacy gate entirely (2026-12-23).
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
guard=$(printf '%s\n' "$touched" | grep -E '^(RETURNS-[A-Z0-9]+\.md|QUEUE-[A-Z0-9]+\.md|docs/DISPATCH\.tsv|docs/CROUPIER\.tsv|docs/feed/placed\.tsv|docs/bridge/DESK-RULES\.md)$' | sort -u)
if [ -z "$guard" ]; then
    echo "PREPUSH_SKIP no ledger, queue or rules file in this push"
    exit 0
fi
echo "PREPUSH ledger/queue/rules push touches:"
printf '  %s\n' $guard
# The restricted-value list is the second line of defence and it lives outside this repository: a checker that
# carries the values it looks for is the next disclosure. A ledger push without it is refused, because the class
# this push can carry is the class the list knows about - and a gate that silently ran only half its checks on
# the surface where the leak happened is the gate that printed fail=0 tonight.
values="${BRIDGE_PRIVACY_VALUES:-${INSTINCT_CLONE:-/home/sandbox/work/instinct}/returns/RESTRICTED-VALUES.tsv}"
if [ ! -r "$values" ]; then
    echo "PREPUSH_REFUSED the private restricted-value list is not readable at $values"
    echo "  It lives in goreda/instinct (private) at returns/RESTRICTED-VALUES.tsv; the desk and the seat that pushes hold it."
    echo "  Set BRIDGE_PRIVACY_VALUES to a readable copy, or check out goreda/instinct, and run again."
    exit 1
fi
BRIDGE_PRIVACY_VALUES="$values" python3 tools/check-bridge-privacy.py || { echo "PREPUSH_REFUSED check-bridge-privacy.py found a hit; a hit is a stop"; exit 1; }
echo "PREPUSH_OK"
