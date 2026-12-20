#!/bin/sh
# Publish an already-built gor.app as a store entry the build-free install takes (owner 2026-12-19:
# the artifact route must work without CI).
#
# Usage: gor-artifact-publish.sh --app <path/to/gor.app> --commit <40-hex> [--store DIR] [--out DIR]
#                                 [--export-provider true|false]
#
# Writes gor.zip, gor.zip.sha256 and MANIFEST into a staging directory and makes them visible under
# <store>/<commit>/ with one rename, so an install either sees a complete entry or none. Same layout and
# same MANIFEST keys as the CI producer, so tools/gor-artifact-verify.sh cannot tell them apart.
set -u

say() { printf 'artifact: %s\n' "$*" >&2; }
die() { say "$*"; exit 1; }

sha256_of() {
    if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" | awk 'NR==1{print $1}'
    else sha256sum "$1" | awk 'NR==1{print $1}'; fi
}
bytes_of() {
    if _v=$(stat -f '%z' "$1" 2>/dev/null); then printf '%s' "$_v"; else stat -c '%s' "$1" 2>/dev/null; fi
}
kib_of() { du -sk "$1" 2>/dev/null | awk 'NR==1{print $1*1024}'; }

app=""; commit=""; store="${GOR_ARTIFACT_STORE:-/Users/Shared/gor-artifacts}"; out=""; provider=""
while [ "$#" -gt 0 ]; do
    case "$1" in
        --app) app=$2; shift 2 ;;
        --commit) commit=$2; shift 2 ;;
        --store) store=$2; shift 2 ;;
        --out) out=$2; shift 2 ;;
        --export-provider) provider=$2; shift 2 ;;
        -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
        *) die "unknown option $1" ;;
    esac
done

[ -n "$app" ] || die "--app is required"
[ -d "$app" ] || die "no app bundle at $app"
[ -x "$app/Contents/MacOS/gor" ] || die "no executable at $app/Contents/MacOS/gor"
grep -q 'com.gokcebalkan.gor' "$app/Contents/Info.plist" 2>/dev/null || die "$app does not carry the gor bundle id"
case "$commit" in ''|*[!0-9a-f]*) die "--commit must be the delivery commit, 40 lowercase hex; got '$commit'" ;; esac
[ ${#commit} -eq 40 ] || die "--commit must be 40 hex characters; got ${#commit}"

# The export provider is linked into the binary and cannot be read back out of it. build.sh passes the
# truth; a hand-run publish says so, because an artifact claiming a provider it lacks would install an
# app that cannot export.
if [ -z "$provider" ]; then
    provider=true
    say "export_provider=true (assumed; pass --export-provider false if this build had no provider)"
fi
case "$provider" in true|false) : ;; *) die "--export-provider must be true or false" ;; esac

out_defaulted=""
if [ -z "$out" ]; then
    out=$(mktemp -d "${TMPDIR:-/tmp}/gor-artifact-out.XXXXXX") || die "no temp directory"
    out_defaulted=1
fi
mkdir -p "$out" || die "cannot create $out"
rm -f "$out/gor.zip" "$out/gor.zip.sha256" "$out/MANIFEST"

if command -v ditto >/dev/null 2>&1; then
    ditto -c -k --sequesterRsrc --keepParent "$app" "$out/gor.zip" || die "ditto failed for $app"
else
    ( cd "$(dirname "$app")" && zip -qry "$out/gor.zip" "$(basename "$app")" ) || die "zip failed for $app"
fi
zip_sha=$(sha256_of "$out/gor.zip") || die "cannot hash $out/gor.zip"
[ -n "$zip_sha" ] || die "empty hash for $out/gor.zip"
printf '%s  gor.zip\n' "$zip_sha" > "$out/gor.zip.sha256" || die "cannot write the sidecar"
zip_bytes=$(bytes_of "$out/gor.zip")
app_bytes=$(kib_of "$app")
build_id=$(sed -n 's/^commit=//p' "$app/Contents/Resources/build-id.txt" 2>/dev/null | head -1)
{
    printf 'schema=1\n'
    printf 'commit=%s\n' "$commit"
    printf 'zip_sha256=%s\n' "$zip_sha"
    printf 'zip_bytes=%s\n' "$zip_bytes"
    printf 'app_bytes=%s\n' "$app_bytes"
    printf 'build_id=%s\n' "${build_id:-unknown}"
    printf 'export_provider=%s\n' "$provider"
    printf 'built_at=%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    printf 'workflow_run=local\n'
    printf 'runner=%s\n' "$(hostname 2>/dev/null || echo unknown)"
} > "$out/MANIFEST" || die "cannot write MANIFEST"

stage="$store/.staging-$commit-$$"
if ! {
    mkdir -p "$store" &&
    rm -rf "$stage" &&
    mkdir -p "$stage" &&
    install -m 0644 "$out/gor.zip" "$stage/gor.zip" &&
    install -m 0644 "$out/gor.zip.sha256" "$stage/gor.zip.sha256" &&
    install -m 0644 "$out/MANIFEST" "$stage/MANIFEST" &&
    chmod 0755 "$stage" &&
    rm -rf "$store/$commit" &&
    mv "$stage" "$store/$commit"
}; then
    die "could not publish to $store (write failed); nothing published"
fi
if [ ! -f "$store/$commit/MANIFEST" ] || [ ! -f "$store/$commit/gor.zip" ] || [ ! -f "$store/$commit/gor.zip.sha256" ]; then
    die "publish returned success but $store/$commit is incomplete"
fi

ls -1dt "$store"/*/ 2>/dev/null | grep -v "/$commit/$" | tail -n +6 | while read -r old; do
    say "retention: removing $old"
    rm -rf "$old"
done

[ -z "$out_defaulted" ] || rm -rf "$out"
printf 'ARTIFACT published commit=%s zip_bytes=%s app_bytes=%s zip_sha256=%s export_provider=%s store=%s\n' \
    "$(printf '%s' "$commit" | cut -c1-12)" "$zip_bytes" "$app_bytes" "$(printf '%s' "$zip_sha" | cut -c1-12)" "$provider" "$store/$commit"
exit 0
