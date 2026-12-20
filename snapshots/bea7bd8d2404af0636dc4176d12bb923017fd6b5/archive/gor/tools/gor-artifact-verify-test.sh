#!/bin/sh
# Exercises tools/gor-artifact-verify.sh's gate on any POSIX box: a good artifact stages, and every
# kind of doubt refuses without touching the stage target. shasum, unzip and codesign are stubbed here;
# the gate's own decision logic is the real one.
set -u
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/gor-artifact-test.XXXXXX")
stub="$work/stub"; mkdir -p "$stub"
pass=0; fail=0
note() { printf '%s\n' "$*"; }
check() { if [ "$2" = "$3" ]; then pass=$((pass+1)); note "PASS $1"; else fail=$((fail+1)); note "FAIL $1 expected=$2 actual=$3"; fi }

# --- stubs ------------------------------------------------------------------
# A 64-hex digest without a real sha256: the gate checks shape, length and agreement, not the algorithm.
cat > "$stub/shasum" <<'EOS'
#!/bin/sh
for a in "$@"; do f=$a; done
[ -f "$f" ] || exit 1
h=$(md5sum "$f" | awk '{print $1}')
printf '%s%s  %s\n' "$h" "$h" "$f"
EOS
cat > "$stub/unzip" <<'EOS'
#!/bin/sh
# unzip -q ZIP -d DIR
zip=$2; dir=$4
[ -f "$zip" ] || exit 1
mkdir -p "$dir/gor.app/Contents/MacOS" "$dir/gor.app/Contents/Resources"
printf 'binary' > "$dir/gor.app/Contents/MacOS/gor"; chmod +x "$dir/gor.app/Contents/MacOS/gor"
printf '<plist><string>com.gokcebalkan.gor</string></plist>\n' > "$dir/gor.app/Contents/Info.plist"
EOS
cat > "$stub/codesign" <<'EOS'
#!/bin/sh
case "$1" in
  --verify) [ "${SIG_STATE:-good}" = good ] && exit 0 || exit 1 ;;
  -d)       printf 'TeamIdentifier=%s\n' "${SIG_TEAM:-none}"; exit 0 ;;
esac
exit 0
EOS
chmod +x "$stub"/*
PATH="$stub:$PATH"; export PATH

# --- fixtures ---------------------------------------------------------------
SHA=0123456789abcdef0123456789abcdef01234567
art="$work/art"; mkdir -p "$art"
printf 'product bytes' > "$art/gor.zip"
good=$("$stub/shasum" "$art/gor.zip" | awk '{print $1}')
printf '%s  gor.zip\n' "$good" > "$art/gor.zip.sha256"
printf 'schema=1\ncommit=%s\nzip_sha256=%s\nbuild_id=deadbeef\nexport_provider=true\n' "$SHA" "$good" > "$art/MANIFEST"
chmod 755 "$art"; chmod 644 "$art"/*

. "$here/gor-artifact-verify.sh"

stage() { GOR_ARTIFACT_STAGE_APP="$1" GOR_ARTIFACT_EXPECT_SHA="${2:-$SHA}" GOR_ARTIFACT_DIR="${3:-$art}" SIG_STATE="${4:-good}" gor_artifact_stage; }

# 1. no directory -> refuse (the inert case)
GOR_ARTIFACT_DIR= GOR_ARTIFACT_EXPECT_SHA="$SHA" gor_artifact_stage; check "no GOR_ARTIFACT_DIR refuses" 1 $?
# 2. good artifact -> staged
stage "$work/t2.app"; check "good artifact stages" 0 $?
[ -x "$work/t2.app/Contents/MacOS/gor" ] && check "staged app present" yes yes || check "staged app present" yes no
# 3. a bad hash refuses and leaves the previous stage target untouched
printf 'old bundle' > "$work/t3.marker"; mkdir -p "$work/t3.app"; printf 'old' > "$work/t3.app/keep"
printf 'deadbeef  gor.zip\n' > "$art/gor.zip.sha256"
stage "$work/t3.app"; check "bad sha256 refuses" 1 $?
[ -f "$work/t3.app/keep" ] && check "refusal leaves the stage target alone" yes yes || check "refusal leaves the stage target alone" yes no
printf '%s  gor.zip\n' "$good" > "$art/gor.zip.sha256"
# 4. a manifest that names another commit refuses (stale artifact)
stage "$work/t4.app" 1111111111111111111111111111111111111111; check "commit mismatch refuses" 1 $?
# 5. no expected commit at all refuses: nothing to bind the bytes to
GOR_ARTIFACT_STAGE_APP="$work/t5.app" GOR_ARTIFACT_EXPECT_SHA= GOR_ARTIFACT_DIR="$art" gor_artifact_stage
check "no expected commit refuses" 1 $?
# 6. missing manifest refuses
mv "$art/MANIFEST" "$work/MANIFEST.bak"
stage "$work/t6.app"; check "missing MANIFEST refuses" 1 $?
mv "$work/MANIFEST.bak" "$art/MANIFEST"
# 7. export provider absent refuses (the app would lose export)
sed 's/export_provider=true/export_provider=false/' "$art/MANIFEST" > "$art/M2" && mv "$art/M2" "$art/MANIFEST"; chmod 644 "$art/MANIFEST"
stage "$work/t7.app"; check "export_provider=false refuses" 1 $?
printf 'schema=1\ncommit=%s\nzip_sha256=%s\nbuild_id=deadbeef\nexport_provider=true\n' "$SHA" "$good" > "$art/MANIFEST"; chmod 644 "$art/MANIFEST"
# 8. bad signature refuses
stage "$work/t8.app" "$SHA" "$art" bad; check "bad signature refuses" 1 $?
# 9. missing sidecar refuses
rm -f "$art/gor.zip.sha256"
stage "$work/t9.app"; check "missing sidecar refuses" 1 $?
printf '%s  gor.zip\n' "$good" > "$art/gor.zip.sha256"; chmod 644 "$art/gor.zip.sha256"
# 10. team pin: good signature, wrong team -> refuse
stage "$work/t10.app" "$SHA" "$art" good; check "good artifact still stages after the fixtures are restored" 0 $?
GOR_ARTIFACT_TEAM=ABCDE12345 stage "$work/t11.app"; check "wrong TeamIdentifier refuses" 1 $?
# 11. a store entry anyone could write refuses
mkdir -p "$work/open"; cp "$art/gor.zip" "$art/gor.zip.sha256" "$art/MANIFEST" "$work/open/"; chmod 777 "$work/open"
stage "$work/t12.app" "$SHA" "$work/open"; check "world-writable store entry refuses" 1 $?
# 12. a symlinked zip refuses (the bytes could be swapped under the hash)
mkdir -p "$work/alias"; cp "$art/gor.zip.sha256" "$art/MANIFEST" "$work/alias/"; ln -s "$art/gor.zip" "$work/alias/gor.zip"
stage "$work/t13.app" "$SHA" "$work/alias"; check "symlinked zip refuses" 1 $?

rm -rf "$work"
note "result: pass=$pass fail=$fail"
[ "$fail" = 0 ]
