#!/bin/sh
# The only path that pushes bridge main (rule 206).
#
# The reason this exists: on 2026-12-23 at 07:58 a push ran on the line after tools/bridge-prepush.sh exited
# non-zero. prepush was declining to certify - the restricted-values file was not readable in that clone - and the
# shell chain treated the refusal as a line in the scrollback and pushed the next line anyway. The content it
# pushed carried two restricted locations onto a public branch, and they were live for four minutes.
#
# A refusal that does not stop the thing it guards is not a check. So the push is not a bare `git push` any more:
# it is this script, and this script cannot reach the push unless prepush exited zero.
#
#   tools/bridge-push.sh <rev> [ref]        ref defaults to main
#   BRIDGE_PUSH_URL=<url>                   push target when the clone has no configured remote
#
# It refuses in three cases, all before any push runs:
#   - BRIDGE_PRIVACY_VALUES is unset, so prepush could not certify the restricted class;
#   - the worktree is not at <rev>, so prepush would measure a different tree than the one being pushed;
#   - prepush exited non-zero for any reason.
set -eu

rev="${1:?usage: tools/bridge-push.sh <rev> [ref]}"
ref="${2:-main}"

if [ -z "${BRIDGE_PRIVACY_VALUES:-}" ]; then
  echo "bridge-push: REFUSED - BRIDGE_PRIVACY_VALUES is not set, so prepush cannot certify the restricted class."
  echo "  Point it at a readable copy of returns/RESTRICTED-VALUES.tsv from goreda/instinct."
  exit 1
fi

head="$(git rev-parse HEAD)"
want="$(git rev-parse "$rev")"
if [ "$head" != "$want" ]; then
  echo "bridge-push: REFUSED - this worktree is at $head, not at $rev; prepush measures the tree it runs in."
  exit 1
fi

if ! bash tools/bridge-prepush.sh; then
  echo "bridge-push: REFUSED - prepush did not exit zero. Nothing was pushed."
  exit 1
fi

# The target is $BRIDGE_PUSH_URL when set, otherwise origin. A seat whose clone carries the push URL out of band
# (the croupier clone has no configured remote) sets it; the URL is never echoed, because it carries a token.
git push "${BRIDGE_PUSH_URL:-origin}" "$rev:$ref"
