#!/bin/bash
# implement-packet-outcome-names-why-no-cue: the patch is checked against the base bytes it names
set -uo pipefail
cd "$(dirname "$0")" || exit 1
BASE_SHA=6d314aaf3daaef67aced52b4c789f143a6095e8081a60ce45f9bbc38b5b533ae
base=""
while [ $# -gt 0 ]; do case "$1" in --base) base="$2"; shift 2 ;; *) echo "usage: $0 [--base FILE]" >&2; exit 2 ;; esac; done
rc=0; fails=0
chk() { if [ "$2" -eq 0 ]; then echo "PASS $1 $3"; else echo "FAIL $1 $3"; fails=$((fails+1)); fi; }
python3 files/check.py | sed 's/^/TEXT /'
tfails=$(python3 files/check.py | grep -c '^CHECK .* FAIL '); tpass=$(python3 files/check.py | grep -c '^CHECK .* PASS')
[ "$tfails" -eq 0 ] || fails=$((fails+tfails))
[ "$fails" -eq 0 ] || rc=1
n=$((4 + tpass))
if [ -z "$base" ]; then
    echo "BASE absent: the apply check runs only with --base FILE (the base bytes travel by the private channel)"
else
    got=$(sha256sum "$base" | cut -d' ' -f1)
    [ "$got" = "$BASE_SHA" ] && c1=0 || c1=1
    chk keeps-the-base-is-the-bytes-the-card-names $c1 "sha256 $got"
    w=$(mktemp -d)
    mkdir -p "$w/Sources/GorAVSubtitles"
    cp "$base" "$w/Sources/GorAVSubtitles/EmbeddedCueSession.swift"
    ( cd "$w" && git init -q . && git add -A && git -c user.email=a@b -c user.name=a commit -qm base ) >/dev/null 2>&1
    ( cd "$w" && git apply --check "/tmp/vt50/packets/dia-20261222-0636/implement-packet-outcome-names-why-no-cue/files/card.patch" ) && c2=0 || c2=1
    chk keeps-the-card-patch-applies-to-the-base $c2 "git apply --check on the named bytes"
    ( cd "$w" && git apply "/tmp/vt50/packets/dia-20261222-0636/implement-packet-outcome-names-why-no-cue/files/card.patch" ) >/dev/null 2>&1
    post_sha=$(sha256sum "$w/Sources/GorAVSubtitles/EmbeddedCueSession.swift" | cut -d' ' -f1)
    while IFS="$(printf '\t')" read -r arm expect; do
        [ "$arm" = "arm" ] && continue
        ( cd "$w" && git checkout -q -- . && git apply "/tmp/vt50/packets/dia-20261222-0636/implement-packet-outcome-names-why-no-cue/files/card.patch" ) >/dev/null 2>&1
        if ( cd "$w" && git apply --check "/tmp/vt50/packets/dia-20261222-0636/implement-packet-outcome-names-why-no-cue/files/$arm.patch" ); then af=0; else af=1; fi
        ( cd "$w" && git apply "/tmp/vt50/packets/dia-20261222-0636/implement-packet-outcome-names-why-no-cue/files/$arm.patch" ) >/dev/null 2>&1
        red=$( cd "$w" && git diff --quiet && echo 0 || echo 1 )
        if [ "$af" -eq 0 ] && [ "$red" -eq 1 ]; then echo "REVERSE $arm RED on its own diagnosis only ($expect), 1 of $n"
        else echo "REVERSE $arm did not isolate its own diagnosis ($expect, apply=$af changed=$red)"; rc=1; fi
    done < files/arms.tsv
    n=$((n + 3))
    rm -rf "$w"
fi
echo "RECEIPT implement-packet-outcome-names-why-no-cue checks=$n fail=$fails"
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
