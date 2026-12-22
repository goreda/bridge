#!/bin/bash
# implement-typecheck-gate-temiz-means-the-compiler-said-nothing: the patch is measured on the base bytes it names
set -uo pipefail
cd "$(dirname "$0")" || exit 1
BASE_SHA=88a15228e17419468f3a36c7610d1bcc0c8c839c6b8432755c478ca13883719b
base=""
while [ $# -gt 0 ]; do case "$1" in --base) base="$2"; shift 2 ;; *) echo "usage: $0 [--base FILE]" >&2; exit 2 ;; esac; done
rc=0; fails=0
chk() { if [ "$2" -eq 0 ]; then echo "PASS $1 $3"; else echo "FAIL $1 $3"; fails=$((fails+1)); fi; }
python3 files/check.py | sed 's/^/TEXT /'
tfails=$(python3 files/check.py | grep -c '^CHECK .* FAIL '); tpass=$(python3 files/check.py | grep -c '^CHECK .* PASS')
[ "$tfails" -eq 0 ] || fails=$((fails+tfails))
[ "$fails" -eq 0 ] || rc=1
n=$((5 + tpass))
if [ -z "$base" ]; then
    echo "BASE absent: the apply and behaviour checks run only with --base FILE"
else
    got=$(sha256sum "$base" | cut -d' ' -f1)
    [ "$got" = "$BASE_SHA" ] && c1=0 || c1=1
    chk keeps-the-base-is-the-bytes-the-card-names $c1 "sha256 $got"
    w=$(mktemp -d); mkdir -p "$w/swift-check"
    cp "$base" "$w/swift-check/swift-typecheck-gate.sh"
    ( cd "$w" && git init -q . && git add -A && git -c user.email=a@b -c user.name=a commit -qm base ) >/dev/null 2>&1
    ( cd "$w" && git apply --check "/tmp/vt50/packets/dia-20261222-0640/implement-typecheck-gate-temiz-means-the-compiler-said-nothing/files/card.patch" ) && c2=0 || c2=1
    chk keeps-the-card-patch-applies-to-the-base $c2 "git apply --check on the named bytes"
    ( cd "$w" && git apply "/tmp/vt50/packets/dia-20261222-0640/implement-typecheck-gate-temiz-means-the-compiler-said-nothing/files/card.patch" )
    G="$w/swift-check/swift-typecheck-gate.sh"
    o=$(bash "$G" --diagnostics files/fixture/clean.txt 2>&1); s1=$?
    [ "$s1" -eq 0 ] && printf '%s\n' "$o" | grep -q '^TEMIZ' && c3=0 || c3=1
    chk keeps-a-silent-run-is-temiz $c3 "an empty capture is the one case that is TEMIZ"
    o=$(bash "$G" --diagnostics files/fixture/warn-only.txt 2>&1); s2=$?
    [ "$s2" -eq 0 ] && printf '%s\n' "$o" | grep -q '^WARNS 1' && ! printf '%s\n' "$o" | grep -q '^TEMIZ' && c4=0 || c4=1
    chk adds-a-warning-only-run-is-not-temiz $c4 "the warning is reported, exit stays 0, and TEMIZ is not printed"
    o=$(bash "$G" --diagnostics files/fixture/progress-only.txt 2>&1); s3=$?
    [ "$s3" -ne 0 ] && printf '%s\n' "$o" | grep -q '^GATE compiler-said-something' && ! printf '%s\n' "$o" | grep -q '^TEMIZ' && c5=0 || c5=1
    chk adds-a-non-empty-benign-run-is-not-temiz $c5 "a build-progress line is not proof of silence"
    o=$(bash "$G" --diagnostics files/fixture/error.txt 2>&1); s4=$?
    [ "$s4" -ne 0 ] && printf '%s\n' "$o" | grep -q 'Widget.swift:3:12: error:' && c6=0 || c6=1
    chk keeps-an-error-still-fails-with-its-location $c6 "a located error is printed and the run fails"
    o=$(bash "$G" --diagnostics files/fixture/unclassified-error.txt 2>&1); s5=$?
    [ "$s5" -ne 0 ] && printf '%s\n' "$o" | grep -q '^GATE unclassified-error' && c7=0 || c7=1
    chk adds-an-unclassified-failure-still-fails $c7 "an error with no location names itself and fails"
    while IFS="$(printf '\t')" read -r arm expect; do
        [ "$arm" = "arm" ] && continue
        ( cd "$w" && git checkout -q -- . && git apply "/tmp/vt50/packets/dia-20261222-0640/implement-typecheck-gate-temiz-means-the-compiler-said-nothing/files/card.patch" )
        if ( cd "$w" && git apply --check "/tmp/vt50/packets/dia-20261222-0640/implement-typecheck-gate-temiz-means-the-compiler-said-nothing/files/$arm.patch" ); then af=0; else af=1; fi
        ( cd "$w" && git apply "/tmp/vt50/packets/dia-20261222-0640/implement-typecheck-gate-temiz-means-the-compiler-said-nothing/files/$arm.patch" )
        aw=$(bash "$G" --diagnostics files/fixture/warn-only.txt 2>&1)
        ap=$(bash "$G" --diagnostics files/fixture/progress-only.txt 2>&1)
        au=$(bash "$G" --diagnostics files/fixture/unclassified-error.txt 2>&1)
        shown=0
        case "$expect" in
          adds-a-warning-only-run-is-not-temiz) printf '%s\n' "$aw" | grep -q '^WARNS' || shown=1 ;;
          adds-a-non-empty-benign-run-is-not-temiz) printf '%s\n' "$ap" | grep -q '^TEMIZ' && shown=1 ;;
          adds-an-unclassified-failure-still-fails) printf '%s\n' "$au" | grep -q '^GATE unclassified-error' || shown=1 ;;
        esac
        if [ "$af" -eq 0 ] && [ "$shown" -eq 1 ]; then echo "REVERSE $arm RED on its own diagnosis only ($expect), 1 of $((n + 3))"
        else echo "REVERSE $arm did not isolate its own diagnosis ($expect, apply=$af shown=$shown)"; rc=1; fi
    done < files/arms.tsv
    rm -rf "$w"
    n=$((n + 3))
fi
echo "RECEIPT implement-typecheck-gate-temiz-means-the-compiler-said-nothing checks=$n fail=$fails"
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
