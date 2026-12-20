#!/bin/sh
# One command proves the artifact route with no CI and no compiler in it:
#   publish a built gor.app into a store, then let the real install gate stage it.
#
#   sh tools/gor-artifact-selftest.sh                 # synthetic bundle, any POSIX box
#   sh tools/gor-artifact-selftest.sh --app ~/gor.app # a real built bundle (macOS signs it ad-hoc here)
#
# Prints one line per check, the gate's own seconds, and a final result line. Exit 0 only when every
# check passes.
set -u
here=$(cd "$(dirname "$0")" && pwd)
app=""; keep=""
while [ "$#" -gt 0 ]; do
    case "$1" in
        --app) app=$2; shift 2 ;;
        --keep) keep=1; shift ;;
        *) echo "unknown option $1" >&2; exit 2 ;;
    esac
done
work=$(mktemp -d "${TMPDIR:-/tmp}/gor-artifact-selftest.XXXXXX") || exit 1
[ -n "$keep" ] || trap 'rm -rf "$work"' EXIT
pass=0; fail=0
check() { if [ "$2" = "$3" ]; then pass=$((pass+1)); echo "PASS $1"; else fail=$((fail+1)); echo "FAIL $1 expected=$2 actual=$3"; fi; }
# Milliseconds where the clock offers them, whole seconds where it does not (macOS date has no %N).
now_ms() { _t=$(date +%s%N 2>/dev/null); case "$_t" in ''|*[!0-9]*) echo $(( $(date +%s) * 1000 )) ;; *) echo $(( _t / 1000000 )) ;; esac; }

# codesign is the one macOS-only check in the gate: on a box without it, a stub answers, so the gate's
# decision logic is still the real one.
if ! command -v codesign >/dev/null 2>&1; then
    mkdir -p "$work/stub"
    printf '#!/bin/sh\ncase "$1" in -d) printf "TeamIdentifier=none\\n";; esac\nexit 0\n' > "$work/stub/codesign"
    chmod +x "$work/stub/codesign"
    PATH="$work/stub:$PATH"; export PATH
fi

if [ -z "$app" ]; then
    app="$work/gor.app"
    mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
    printf 'binary' > "$app/Contents/MacOS/gor"; chmod +x "$app/Contents/MacOS/gor"
    printf '<plist><string>com.gokcebalkan.gor</string></plist>\n' > "$app/Contents/Info.plist"
    i=1; while [ "$i" -le 50 ]; do printf 'lua %s\n' "$i" > "$app/Contents/Resources/s$i.lua"; i=$((i+1)); done
    printf 'commit=selftest-build\nidentity_kind=source-manifest-sha256\ntree=unknown\ndelivery=unknown\n' > "$app/Contents/Resources/build-id.txt"
    if command -v codesign >/dev/null 2>&1; then
        codesign --force --sign - "$app" >/dev/null 2>&1 || { echo "FAIL could not ad-hoc sign the synthetic bundle"; exit 1; }
    fi
else
    [ -d "$app" ] || { echo "FAIL no app bundle at $app"; exit 1; }
fi

sha=$(printf 'selftest%s' "$(date +%s)" | (command -v shasum >/dev/null 2>&1 && shasum -a 256 || sha256sum) | cut -c1-40)
store="$work/store"

echo "== publish (local, no CI)"
pub=$(sh "$here/gor-artifact-publish.sh" --app "$app" --commit "$sha" --store "$store" 2>&1); pub_rc=$?
echo "$pub" | sed 's/^/   /'
check "publisher exits 0" 0 "$pub_rc"
check "store entry has the three files" 3 "$(find "$store/$sha" -maxdepth 1 -type f 2>/dev/null | wc -l | tr -d ' ')"

echo "== install gate (the real tools/gor-artifact-verify.sh)"
. "$here/gor-artifact-verify.sh"
t0=$(now_ms)
GOR_ARTIFACT_DIR="$store/$sha" GOR_ARTIFACT_EXPECT_SHA="$sha" GOR_ARTIFACT_STAGE_APP="$work/staged.app" \
    gor_artifact_stage > "$work/gate.out" 2>&1; gate_rc=$?
t1=$(now_ms)
gate_ms=$(( t1 - t0 ))
sed 's/^/   /' "$work/gate.out"
check "gate stages the published artifact" 0 "$gate_rc"
[ -x "$work/staged.app/Contents/MacOS/gor" ] && check "staged app has its executable" yes yes || check "staged app has its executable" yes no

echo "== refusals"
printf 'x' >> "$store/$sha/gor.zip"
GOR_ARTIFACT_DIR="$store/$sha" GOR_ARTIFACT_EXPECT_SHA="$sha" GOR_ARTIFACT_STAGE_APP="$work/staged.app" \
    gor_artifact_stage > "$work/gate2.out" 2>&1; check "tampered zip refuses" 1 $?
[ -x "$work/staged.app/Contents/MacOS/gor" ] && check "refusal leaves the staged app alone" yes yes || check "refusal leaves the staged app alone" yes no
GOR_ARTIFACT_DIR="$store/$sha" GOR_ARTIFACT_EXPECT_SHA="1111111111111111111111111111111111111111" GOR_ARTIFACT_STAGE_APP="$work/x.app" \
    gor_artifact_stage > "$work/gate3.out" 2>&1; check "commit mismatch refuses" 1 $?

echo "result: pass=$pass fail=$fail gate_ms=$gate_ms commit=$(printf '%s' "$sha" | cut -c1-12)"
[ "$fail" = 0 ]
