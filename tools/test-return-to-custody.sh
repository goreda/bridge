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
fixture_ledger="$base/DISPATCH.tsv"
printf 'card\tlab\tstatus\treturned_at\n%s\t1ns\treturned\t\n' "$card" > "$fixture_ledger"
out=$(python3 "$TOOL" --card "$card" --lab 1ns --received-at 2026-12-30 --dispatch "$fixture_ledger" --workdir "$work" 2>&1); rc=$?
row=$(git -C "$fixture" show main:"originals/2026-12-30-1ns/CUSTODY.tsv" 2>/dev/null | awk -F'\t' -v c="$card" '$2==c{print $1"\t"$5}')
want=$(sha256sum "$ROOT/returns/$card"/* 2>/dev/null | head -1 | cut -d' ' -f1)
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q '^CUSTODY_PUSHED' && [ -n "$row" ] && printf '%s' "$row" | grep -q "$want"; then
    say OK 'a return is copied in with its own sha256 and the push lands'
else
    say FAIL "first push: rc=$rc row=$row want=$want out=$(printf '%s' "$out" | tail -1)"; fails=$((fails+1))
fi

before=$(git -C "$fixture" rev-list --count main)
fixture_ledger="$base/DISPATCH.tsv"
printf 'card\tlab\tstatus\treturned_at\n%s\t1ns\treturned\t\n' "$card" > "$fixture_ledger"
out=$(python3 "$TOOL" --card "$card" --lab 1ns --received-at 2026-12-30 --dispatch "$fixture_ledger" --workdir "$work" 2>&1); rc=$?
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

# arm 4: the shape that actually arrives - a directory of files plus RECEIPT.txt, handed over rather than written into
# returns/<card>. It must push, copy the receipt, and write returned_at on the ledger row it is given.
arrived="$base/arrived"
mkdir -p "$arrived"
printf 'the return as it came\n' > "$arrived/ANSWER.md"
printf 'card\tfixture-card\nfile\tbytes\tsha256\nANSWER.md\t21\tdeadbeef\n' > "$arrived/RECEIPT.txt"
ledger="$base/DISPATCH.tsv"
printf 'card\tlab\tstatus\treturned_at\nfixture-card\t1ns\treturned\t\n' > "$ledger"
out=$(python3 "$TOOL" --card fixture-card --dir "$arrived" --lab 1ns --received-at 2026-12-31 --dispatch "$ledger" --workdir "$work" 2>&1); rc=$?
row=$(awk -F'\t' '$1=="fixture-card"{print $4}' "$ledger")
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q '^CUSTODY_PUSHED' && printf '%s' "$out" | grep -q '^DISPATCH_RETURNED_AT' && [ -n "$row" ]; then
    say OK 'a hand-delivered directory with RECEIPT.txt pushes and writes returned_at on the row'
else
    say FAIL "arrived shape: rc=$rc row=$row out=$(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; fails=$((fails+1))
fi

# arm 5: the documented manual path - a return already stored somewhere this tool cannot push from
ledger2="$base/DISPATCH2.tsv"
printf 'card\tlab\tstatus\treturned_at\nheld-elsewhere\t1ns\treturned\t\n' > "$ledger2"
before=$(git -C "$fixture" rev-list --count main)
out=$(python3 "$TOOL" --card held-elsewhere --record-only --returned-at 2026-12-31T11:00:00+03:00 --held-at /some/box/return --dispatch "$ledger2" 2>&1); rc=$?
after=$(git -C "$fixture" rev-list --count main)
row2=$(awk -F'\t' '$1=="held-elsewhere"{print $4}' "$ledger2")
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q '^RETURN_RECORDED' && [ "$before" = "$after" ] && [ -n "$row2" ]; then
    say OK 'the manual path records an arrival and pushes nothing'
else
    say FAIL "record-only: rc=$rc row=$row2 commits $before->$after"; fails=$((fails+1))
fi

# arm 6: a card that comes back a SECOND time with new files. Idempotence is by the row, not by the card - a tar
# first and fixtures later is one card and two batches, and the card being recorded must not refuse the fixtures.
second="$base/second"
mkdir -p "$second"
printf 'a second file for a card already recorded\n' > "$second/EXTRA.md"
ledger3="$base/DISPATCH3.tsv"
printf 'card\tlab\tstatus\treturned_at\n%s\t1ns\treturned\t\n' "$card" > "$ledger3"
rows_before=$(git -C "$fixture" show main:"originals/2026-12-30-1ns/CUSTODY.tsv" 2>/dev/null | awk -F'\t' -v c="$card" '$2==c' | wc -l | tr -d ' ')
before=$(git -C "$fixture" rev-list --count main)
out=$(python3 "$TOOL" --card "$card" --dir "$second" --lab 1ns --received-at 2026-12-30 --dispatch "$ledger3" --workdir "$work" 2>&1); rc=$?
after=$(git -C "$fixture" rev-list --count main)
rows=$(git -C "$fixture" show main:"originals/2026-12-30-1ns/CUSTODY.tsv" 2>/dev/null | awk -F'\t' -v c="$card" '$2==c' | wc -l | tr -d ' ')
# the card's rows must grow by exactly one: the first batch's files stay, the new file is one new row
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q '^CUSTODY_NEW_FILES' && [ "$after" -gt "$before" ] && [ "$rows" = "$((rows_before+1))" ]; then
    say OK 'a card already recorded takes a new file as a new row'
else
    say FAIL "second batch: rc=$rc rows=$rows commits $before->$after out=$(printf '%s' "$out" | tail -1)"; fails=$((fails+1))
fi

before=$(git -C "$fixture" rev-list --count main)
out=$(python3 "$TOOL" --card "$card" --dir "$second" --lab 1ns --received-at 2026-12-30 --dispatch "$ledger3" --workdir "$work" 2>&1); rc=$?
after=$(git -C "$fixture" rev-list --count main)
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q '^CUSTODY_ALREADY_HELD' && [ "$before" = "$after" ]; then
    say OK 'the same file a second time is held: no new row, no new commit'
else
    say FAIL "held repeat: rc=$rc commits $before->$after out=$(printf '%s' "$out" | tail -1)"; fails=$((fails+1))
fi

rm -rf "$base"
printf 'checks=7 fails=%d\n' "$fails"
if [ "$fails" -ne 0 ]; then echo SELFTEST_FAIL; exit 1; fi
echo SELFTEST_OK
