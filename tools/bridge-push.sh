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
#   BRIDGE_PUSH_URL=<url>                   the destination, used only when this clone has no origin remote
#
# The destination: origin when the clone has one, and BRIDGE_PUSH_URL only when it does not, because the case the
# override was added for was a clone with no configured remote. A clone that has both uses origin and says so on a
# line; the value is never echoed, since it carries a token. Approved by main on 2026-12-23 08:15, narrowed to that
# case at 08:20 after a lab read the public diff and saw the override was broader than the reason for it.
#
# It refuses in four cases, all before any push runs:
#   - BRIDGE_PRIVACY_VALUES is unset, so prepush could not certify the restricted class;
#   - the worktree is not at <rev>, so prepush would measure a different tree than the one being pushed;
#   - prepush exited non-zero for any reason;
#   - there is nowhere to push: no origin remote and no BRIDGE_PUSH_URL.
set -e
BRIDGE_PUSH_RECORD="${BRIDGE_PUSH_RECORD:-$HOME/.bridge-push-record.tsv}"

# The one record that a push went through this script. Coverage is measured against it, and a direct git push leaves
# no line here. It is written on the success path, before the exit, or it is not written at all.
record_push() {
    printf '%s\t%s\n' "$(git rev-parse HEAD)" "$(date -Iseconds)" >> "$BRIDGE_PUSH_RECORD"
}

rev="${1:?usage: tools/bridge-push.sh <rev> [ref]}"
ref="${2:-main}"

if [ -z "${BRIDGE_PRIVACY_VALUES:-}" ]; then
  echo "bridge-push: REFUSED - BRIDGE_PRIVACY_VALUES is not set, so prepush cannot certify the restricted class."
  echo "  Point it at a readable copy of returns/RESTRICTED-VALUES.tsv from goreda/instinct."
  exit 1
fi

if git remote get-url origin >/dev/null 2>&1; then
  target=origin
  if [ -n "${BRIDGE_PUSH_URL:-}" ]; then
    echo "bridge-push: BRIDGE_PUSH_URL is set and is not used - this clone has an origin remote, and the push goes to it."
  fi
elif [ -n "${BRIDGE_PUSH_URL:-}" ]; then
  target="$BRIDGE_PUSH_URL"
  echo "bridge-push: this clone has no origin remote; the destination comes from BRIDGE_PUSH_URL."
else
  echo "bridge-push: REFUSED - this clone has no origin remote and BRIDGE_PUSH_URL is not set, so there is nowhere to push."
  exit 1
fi

# One push at a time. Two seats pushing at once used to race: each ran a ~70 s prepush, and whichever
# finished second got a non-fast-forward and started again - a queue that pretended to be luck. The
# lock covers the whole path (fetch, rebase, prepush, push), so a second seat waits instead of racing.
# flock is util-linux; the lock file lives in the git dir, so it is per-clone and never committed.
lock_wait="${BRIDGE_PUSH_LOCK_WAIT:-900}"
gitdir="$(git rev-parse --git-dir)" || { echo "bridge-push: REFUSED - cannot resolve the git dir for the lock."; exit 1; }
lockfile="$gitdir/bridge-push.lock"
exec 9>"$lockfile" || { echo "bridge-push: REFUSED - cannot open $lockfile"; exit 1; }
if [ -s "$lockfile" ]; then
  echo "bridge-push: waiting for the push lock; holder: $(cat "$lockfile" 2>/dev/null || echo unknown)"
fi
if ! flock -w "$lock_wait" 9; then
  echo "bridge-push: REFUSED - the push lock was held for ${lock_wait}s; holder: $(cat "$lockfile" 2>/dev/null || echo unknown)"
  echo "  Nothing was pushed. Re-run when the other seat has finished."
  exit 1
fi
printf 'pid=%s host=%s since=%s\n' "$$" "$(hostname 2>/dev/null || echo -)" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$lockfile"

# Fetch and rebase under the lock, so the tree prepush measures is the tree that will push. A conflict
# stops here rather than at the push, and says so.
#
# 2026-12-25 (main): one writer per ref, and a bounded retry anyway. A single writer does not save you from a
# 43-second prepush against a remote that moves: the fetch happens, prepush runs, and by the time the push
# leaves, the tip has moved. So the whole sequence - fetch, rebase, prepush, push - repeats up to five times,
# and only a rejection that says the remote moved causes a retry. Everything else stops on the first attempt,
# because a refusal that is retried is a refusal that was not read. Never forced: a rejection is answered with
# a rebase onto the new tip, never with --force, and the attempt count is printed on success.
attempt=0
max_attempts="${BRIDGE_PUSH_ATTEMPTS:-5}"
while : ; do
  attempt=$((attempt + 1))
  if [ "${BRIDGE_PUSH_NO_REBASE:-0}" != "1" ]; then
    if git fetch -q origin "$ref" 2>/dev/null; then
      if ! git merge-base --is-ancestor "origin/$ref" HEAD 2>/dev/null; then
        echo "bridge-push: HEAD is behind origin/$ref; rebasing onto it before prepush (attempt $attempt of $max_attempts)."
        if ! git -c user.name=goreda -c user.email=goreda@users.noreply.github.com rebase "origin/$ref" >/dev/null 2>&1; then
          git rebase --abort >/dev/null 2>&1 || true
          echo "bridge-push: REFUSED - the rebase onto origin/$ref conflicted and was aborted. Nothing was pushed."
          exit 1
        fi
      fi
    fi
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

  # prepush may commit (the unresolved-pin population, main 2026-12-29 14:25). If it did, the commit it made is part of
  # what this push carries - otherwise the record would sit in the clone and the next reader would push it by accident.
  moved="$(git rev-parse HEAD)"
  if [ "$moved" != "$want" ]; then
    echo "bridge-push: prepush committed $(git rev-parse --short "$moved"); the push carries HEAD, not the sha it started from."
    rev="$moved"
    want="$moved"
  fi

  if git push "$target" "$rev:$ref"; then
    [ "$attempt" -gt 1 ] && echo "bridge-push: pushed on attempt $attempt of $max_attempts after the remote moved."
    record_push
    exit 0
  fi
  # A rejection means the remote moved between the fetch and the push. Anything else is a real refusal.
  if [ "$attempt" -ge "$max_attempts" ]; then
    echo "bridge-push: REFUSED - the push was rejected $attempt times; the remote kept moving. Nothing was forced."
    exit 1
  fi
  echo "bridge-push: the push was rejected (attempt $attempt of $max_attempts); the remote moved, so fetch, rebase, prepush and retry."
  sleep 2
done

