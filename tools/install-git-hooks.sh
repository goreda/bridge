#!/usr/bin/env bash
# install-git-hooks.sh - put the repository's hooks into this clone's .git/hooks, once per clone.
#
#   bash tools/install-git-hooks.sh [--force]
#
# The hook content lives in tools/git-hooks/ so it is reviewed and versioned like anything else.
# This installer only copies it into place; it refuses to overwrite a different hook without --force.
set -uo pipefail
force=0; [ "${1:-}" = "--force" ] && force=1
root=$(git rev-parse --show-toplevel) || { echo "install-git-hooks: not inside a git repository"; exit 2; }
src="$root/tools/git-hooks/pre-push"
dst="$root/.git/hooks/pre-push"
[ -f "$src" ] || { echo "install-git-hooks: no $src"; exit 2; }
if [ -f "$dst" ] && ! cmp -s "$src" "$dst"; then
  if [ "$force" = "0" ]; then
    echo "install-git-hooks: $dst exists and differs from $src; re-run with --force to replace it"
    exit 3
  fi
fi
mkdir -p "$root/.git/hooks" || exit 2
cp "$src" "$dst" && chmod +x "$dst" || { echo "install-git-hooks: copy failed"; exit 2; }
echo "install-git-hooks: installed $dst"
echo "install-git-hooks: a local hook can still be skipped with git push --no-verify, and a push from"
echo "install-git-hooks: anywhere else never runs it. This raises the floor; it is not a guarantee."
