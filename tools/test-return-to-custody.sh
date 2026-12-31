#!/usr/bin/env bash
# The custody step's own proof: it pushes, it does not push twice, and it refuses over nothing.
#
# main, 2026-12-31 10:34: "Adimi yaz ... Aracin adi ve yeri belli olsun, 'birinin elinde' olmasin. Kabul kriteri komut
# olacak, sembol degil." This file IS the acceptance criterion: bash tools/test-return-to-custody.sh -> SELFTEST_OK.
#
# Three arms against a fixture custody repository (file://, nothing private is touched):
#   1. a return in returns/ is copied in, a CUSTODY.tsv row is written with the file's own sha256, and the push lands
#   2. a second run says CUSTODY_ALREADY_HELD and makes no new commit
#   3. a card with no return directory refuses with CUSTODY_NO_RETURN and exit 2 - a step that reports success over
#      nothing is the defect this whole card exists for
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$HERE")"
TOOL="$HERE/return-to-custody.py"
fails=0
say() { printf '%s %s\n' "$1" "$2"; }

# THE CRITERION MUST SAY THE SAME THING ON EVERY HOST (main, 2026-12-31 10:49). The first version of this file read
# SELFTEST_OK only in a box that already carried two global settings: on a clean host it was checks=3 fails=3 (the
# fixture's branch was `master`, so `show main:` was ambiguous), and with only init.defaultBranch=main it was fails=2
# (the fixture was non-bare, so a push to its checked-out branch was denied). A criterion that depends on the reader's
# git config is not a command, it is a hope. So the fixture is BARE with main as HEAD, and this run ignores the host's
# global and system git configuration outright.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
base=$(mktemp -d)
fixture="$base/fixture.git"
git init -q --bare "$fixture"
git -C "$fixture" symbolic-ref HEAD refs/heads/main
seed="$base/seed"
git clone -q "file://$fixture" "$seed" 2>/dev/null
mkdir -p "$seed/originals"
printf '# returns-custody (fixture)\n' > "$seed/README.md"
git -C "$seed" add -A
git -C "$seed" commit -q -m 'fixture: empty custody'
git -C "$seed" push -q origin HEAD:main
work="$base/work"
git clone -q "file://$fixture" "$work"

card="1ns-280"
out=$(python3 "$TOOL" --card "$card" --lab 1ns --received-at 2026-12-30 --workdir "$work" 2>&1); rc=$?
row=$(git -C "$fixture" show main:"originals/2026-12-30-1ns/CUSTODY.tsv" 2>/dev/null | awk -F'\t' -v c="$card" '$2==c{print $1"\t"$5}')
want=$(sha256sum "$ROOT/returns/$card"/* 2>/dev/null | head -1 | cut -d' ' -f1)
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q '^CUSTODY_PUSHED' && [ -n "$row" ] && printf '%s' "$row" | grep -q "$want"; then
    say OK 'a return is copied in with its own sha256 and the push lands'
else
    say FAIL "first push: rc=$rc row=$row want=$want out=$(printf '%s' "$out" | tail -1)"; fails=$((fails+1))
fi

before=$(git -C "$fixture" rev-list --count main)
out=$(python3 "$TOOL" --card "$card" --lab 1ns --received-at 2026-12-30 --workdir "$work" 2>&1); rc=$?
after=$(git -C "$fixture" rev-list --count main)
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q '^CUSTODY_ALREADY_HELD' && [ "$before" = "$after" ]; then
    say OK 'a second run holds the record still: CUSTODY_ALREADY_HELD and no new commit'
else
    say FAIL "second push: rc=$rc commits $before->$after out=$(printf '%s' "$out" | tail -1)"; fails=$((fails+1))
fi

out=$(python3 "$TOOL" --card no-such-card-anywhere --lab 1ns --workdir "$work" 2>&1); rc=$?
if [ "$rc" -eq 2 ] && printf '%s' "$out" | grep -q '^CUSTODY_NO_RETURN'; then
    say OK 'a card with no return directory refuses with CUSTODY_NO_RETURN and exit 2'
else
    say FAIL "refusal arm: rc=$rc out=$(printf '%s' "$out" | tail -1)"; fails=$((fails+1))
fi

rm -rf "$base"
printf 'checks=3 fails=%d\n' "$fails"
if [ "$fails" -ne 0 ]; then echo SELFTEST_FAIL; exit 1; fi
echo SELFTEST_OK
