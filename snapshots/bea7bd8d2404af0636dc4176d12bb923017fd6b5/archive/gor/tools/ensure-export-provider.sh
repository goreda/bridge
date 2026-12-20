#!/bin/bash
# Called from build.sh (through tools/gor_step.py, step "export provider build"). Builds the static x264/x265/FFmpeg 7.1 export provider ONCE into the per-user cache at ~/Library/Caches/gor/export-provider/<recipe-sha>
# and prints the GOR_EXPORT_PREFIX / GOR_EXPORT_LINK exports on stdout (nothing else goes to stdout). Later updates find it ready and print the exports in under a second.
# First build: about 6 to 10 minutes on Apple silicon (x264 about 1, x265 about 2, FFmpeg about 4; NOT measured, the first run on the owner's Mac records the real time). Hard caps: 20 minutes
# (gor_step limit), build directory 2500 MB (stops the build), kept result 700 MB. The build directory is removed on every exit. Touches no Python, no Homebrew, nothing outside the provider cache.
# The cache lives OUTSIDE <project>/.build on purpose: build.sh:3789 deletes .build whenever gor_clean_key changes, and that key includes Packages/gorav/source-lock.json, so a vendor sync used to delete a 6-10 minute provider and rebuild it. Here a vendor sync costs a Swift rebuild and nothing else.
# cmake/pkg-config missing (neither ships with the Xcode command line tools): a pinned Kitware cmake 3.31.8 binary and a pinned pkgconf 2.3.0 (built with the system clang) are kept under the provider cache's tools/ and put first on PATH; a failed recipe is not retried until the recipe changes or the update runs with GOR_EXPORT_RETRY=1.
# Any failure: prints what failed and the last log lines on stderr, prints no exports, exits 0 so the app still builds (without the provider); build.sh shows the line.
set -uo pipefail
PROJECT="${1:?project dir}"
RECIPE="$PROJECT/tools/build-export-provider-macos.sh"
export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"   # build.sh may run with a short PATH; cmake and pkg-config usually live in Homebrew
[ "$(uname -s)" = Darwin ] && { [ "$(uname -m)" = arm64 ] || [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" = 1 ]; } || { echo "export provider: only built on Apple silicon macOS, skipping" >&2; exit 0; }
[ -f "$RECIPE" ] || { echo "export provider: recipe $RECIPE is missing; building without the provider" >&2; exit 0; }
KEY="$(shasum -a 256 "$RECIPE" | cut -c1-16)"
KEY8="$(printf '%s' "$KEY" | cut -c1-8)"
# Block 2470 J1/J2 (architect 02:55): the key stays the recipe's sha - 2469's wider key was withdrawn. What was wrong was
# where the prefix lived: ~/Library/Caches is purgeable, so a cache eviction turned into a 184 s rebuild. The prefix moves
# to ~/Library/Application Support/gor/provider/<key8>, outside Caches and outside the project tree, and the reuse decision
# prints its own reason instead of leaving a guess. GOR_EXPORT_CACHE (tests, a deliberate override) replaces the root.
CACHE_ROOT="${GOR_EXPORT_CACHE:-$HOME/Library/Application Support/gor/provider}"
LEGACY_ROOT="$HOME/Library/Caches/gor/export-provider"
mkdir -p "$CACHE_ROOT" 2>/dev/null
ROOT="$CACHE_ROOT"; PREFIX="$ROOT/$KEY8"; LOG="$ROOT/build-$KEY.log"; WORK="$ROOT/work-$$"
STATE="$ROOT/provider-state"
# a killed run (SIGKILL after the TERM grace, or a crash) can leave its work directory behind: remove every stale one first
rm -rf "$ROOT"/work-* "$ROOT"/*.partial 2>/dev/null
FAILED="$ROOT/failed-$KEY"
emit() { /bin/bash "$RECIPE" --print-env "$PREFIX"; }
emit_prefix() { /bin/bash "$RECIPE" --print-env "$1"; }
usable() {  # a directory that carries the seven archives and the completion marker: what a fallback may hand back
    local d="$1" lib
    [ -f "$d/.complete" ] || return 1
    for lib in $PROVIDER_LIBS; do [ -s "$d/lib/$lib" ] || return 1; done
    return 0
}
fallback_prefix() {  # the newest provider that still works, other than the one this run failed to build
    local d base best="" best_mtime=0 mtime
    for d in "$ROOT"/*; do
        [ -d "$d" ] || continue
        base="$(basename "$d")"
        case "$base" in "$KEY8"|tools|work-*|failed-*|*.partial) continue ;; esac
        usable "$d" || continue
        mtime=$(stat -f %m "$d" 2>/dev/null || echo 0)
        if [ "$mtime" -gt "$best_mtime" ]; then best_mtime="$mtime"; best="$base"; fi
    done
    [ -n "$best" ] && printf '%s' "$ROOT/$best"
}
prune_old() {  # kept disk is bounded: the current key and one previous survive, with the tools dir; anything older goes
    local d base keep_prev="" prev_mtime=0 mtime
    for d in "$ROOT"/*; do
        [ -d "$d" ] || continue
        base="$(basename "$d")"
        case "$base" in "$KEY8"|tools|work-*|failed-*|*.partial) continue ;; esac
        mtime=$(stat -f %m "$d" 2>/dev/null || echo 0)
        if [ "$mtime" -gt "$prev_mtime" ]; then prev_mtime="$mtime"; keep_prev="$base"; fi
    done
    for d in "$ROOT"/*; do
        [ -d "$d" ] || continue
        base="$(basename "$d")"
        case "$base" in "$KEY8"|"$keep_prev"|tools|work-*|failed-*|*.partial) ;; *) rm -rf "$d" ;; esac
    done
}
STAMP="$PREFIX/.gor-provider-stamp"
PROVIDER_LIBS="libavformat.a libavcodec.a libx264.a libx265.a libswscale.a libswresample.a libavutil.a"
missing_archive() {  # J1: every one of the seven, existence AND a size above zero - never the stamp alone
    local lib
    for lib in $PROVIDER_LIBS; do [ -s "$PREFIX/lib/$lib" ] || { printf '%s' "$lib"; return 0; }; done
    return 1
}
write_stamp() {
    { echo "$KEY"; ( cd "$PREFIX" && shasum -a 256 $(for lib in $PROVIDER_LIBS; do printf 'lib/%s ' "$lib"; done) ); } > "$STAMP"
}
REASON=""
[ "${GOR_PROVIDER_REBUILD:-0}" = 1 ] && REASON="forced(GOR_PROVIDER_REBUILD=1)"
if [ -z "$REASON" ]; then
    if [ ! -f "$STAMP" ]; then
        # J3: the old purgeable prefix may already hold these exact bytes. Adopting it must not rebuild anything.
        if [ ! -d "$PREFIX" ] && [ -f "$LEGACY_ROOT/$KEY/.complete" ] &&
           [ -s "$LEGACY_ROOT/$KEY/lib/libavformat.a" ] && [ -s "$LEGACY_ROOT/$KEY/lib/libavcodec.a" ] &&
           [ -s "$LEGACY_ROOT/$KEY/lib/libx264.a" ] && [ -s "$LEGACY_ROOT/$KEY/lib/libx265.a" ] &&
           [ -s "$LEGACY_ROOT/$KEY/lib/libswscale.a" ] && [ -s "$LEGACY_ROOT/$KEY/lib/libswresample.a" ] &&
           [ -s "$LEGACY_ROOT/$KEY/lib/libavutil.a" ]; then
            if cp -cRp "$LEGACY_ROOT/$KEY" "$PREFIX" 2>/dev/null || cp -Rp "$LEGACY_ROOT/$KEY" "$PREFIX" 2>/dev/null; then
                touch "$PREFIX/.complete"; write_stamp 2>/dev/null
                echo "provider: migrated from Caches $KEY8" >&2
                echo "ok $KEY migrated" > "$STATE"
                prune_old; emit; exit 0
            fi
            REASON="migration-failed"
        else
            REASON="stamp-missing"
        fi
    elif [ "$(head -1 "$STAMP")" != "$KEY" ]; then
        REASON="key-changed($(head -1 "$STAMP" | cut -c1-8)->$KEY8)"
    elif archive="$(missing_archive)"; then
        REASON="archive-missing($archive)"
    elif ! ( cd "$PREFIX" && tail -n +2 "$STAMP" | shasum -a 256 -c - >/dev/null 2>&1 ); then
        REASON="archive-changed"
    fi
fi
if [ -z "$REASON" ]; then
    echo "provider: reused $KEY8" >&2
    echo "ok $KEY reused" > "$STATE"
    prune_old; emit; exit 0
fi
echo "provider: rebuild reason=$REASON" >&2
echo "failed $KEY $REASON" > "$STATE" 2>/dev/null || true
PROVIDER_T0=$(date +%s)
echo "provider: cache miss ($KEY8), building" >&2
if [ -f "$FAILED" ] && [ -z "${GOR_EXPORT_RETRY:-}" ]; then echo "export provider: skipped, this recipe ($KEY) already failed on this Mac: $(cat "$FAILED"). Log: $LOG. A changed recipe retries by itself; to retry now run the update with GOR_EXPORT_RETRY=1. Building without the provider." >&2; exit 0; fi
TOOLS_DIR="$ROOT/tools"
ncpu() { sysctl -n hw.ncpu 2>/dev/null || echo 4; }
bootstrap_cmake() {  # pinned Kitware binary (sha256 cross-checked against cmake.org's published sums), used only when no cmake is on PATH
    local dir="$TOOLS_DIR/cmake-3.31.8" tgz="$TOOLS_DIR/cmake-3.31.8.tar.gz"
    [ -x "$dir/CMake.app/Contents/bin/cmake" ] && return 0
    mkdir -p "$TOOLS_DIR" || return 1
    curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 20 -o "$tgz.part" "https://github.com/Kitware/CMake/releases/download/v3.31.8/cmake-3.31.8-macos-universal.tar.gz" || { rm -f "$tgz.part"; return 1; }
    echo "d1449f969c54d5c00886d5b643340d493dfb3c81cb39ee29b35453395c11ebf7  $tgz.part" | shasum -a 256 -c - >/dev/null 2>&1 || { rm -f "$tgz.part"; return 1; }
    rm -rf "$dir"; mkdir -p "$dir"
    tar -C "$dir" -xzf "$tgz.part" --strip-components 1 || { rm -rf "$dir" "$tgz.part"; return 1; }
    rm -f "$tgz.part" "$tgz"
    [ -x "$dir/CMake.app/Contents/bin/cmake" ]
}
bootstrap_pkg_config() {  # pkgconf 2.3.0 from the pinned tarball, built with the system clang; used only when no pkg-config is on PATH
    local src="$TOOLS_DIR/pkgconf-2.3.0" inst="$TOOLS_DIR/pkgconf-inst" tarball="$TOOLS_DIR/pkgconf-2.3.0.tar.xz"
    [ -x "$inst/bin/pkg-config" ] && return 0
    mkdir -p "$TOOLS_DIR" || return 1
    curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 20 -o "$tarball.part" "https://distfiles.ariadne.space/pkgconf/pkgconf-2.3.0.tar.xz" || { rm -f "$tarball.part"; return 1; }
    echo "3a9080ac51d03615e7c1910a0a2a8df08424892b5f13b0628a204d3fcce0ea8b  $tarball.part" | shasum -a 256 -c - >/dev/null 2>&1 || { rm -f "$tarball.part"; return 1; }
    rm -rf "$src" "$inst"
    tar -C "$TOOLS_DIR" -xJf "$tarball.part" || { rm -rf "$src" "$tarball.part"; return 1; }
    rm -f "$tarball.part" "$tarball"
    ( cd "$src" && ./configure --prefix="$inst" --disable-shared && make -j"$(ncpu)" && make install ) >>"$LOG" 2>&1 || { rm -rf "$src" "$inst"; return 1; }
    rm -rf "$src"
    ln -sf pkgconf "$inst/bin/pkg-config"
    [ -x "$inst/bin/pkg-config" ]
}
mkdir -p "$ROOT" "$WORK"; : > "$LOG"; rm -f "$FAILED"
missing=""; for t in make curl tar shasum clang; do command -v "$t" >/dev/null 2>&1 || missing="$missing $t"; done
if [ -n "$missing" ]; then echo "export provider NOT BUILT: base tool(s) missing:$missing (they come with the Xcode command line tools: xcode-select --install; nothing was installed or changed). Building without the provider." >&2; exit 0; fi
bootstrap_nasm() {  # nasm 2.16.03 (macOS zip, pinned by sha256): x264 and x265 assemble with it when their asm is on
    local dir="$TOOLS_DIR/nasm-2.16.03" zip="$TOOLS_DIR/nasm-2.16.03-macosx.zip"
    [ -x "$dir/nasm" ] && return 0
    curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 20 -o "$zip.part" "https://www.nasm.us/pub/nasm/releasebuilds/2.16.03/macosx/nasm-2.16.03-macosx.zip" || { rm -f "$zip.part"; return 1; }
    echo "0d29bcd8a5fc617333f4549c7c1f93d1866a4a0915c40359e0a8585bb1a5aa75  $zip.part" | shasum -a 256 -c - >/dev/null 2>&1 || { rm -f "$zip.part"; echo "export provider: nasm zip sha256 mismatch" >&2; return 1; }
    mv "$zip.part" "$zip" || return 1
    mkdir -p "$dir" && ( cd "$dir" && unzip -q "$zip" ) || return 1
    [ -x "$dir/nasm" ]
}
command -v cmake >/dev/null 2>&1 || { echo "export provider: no cmake on PATH; fetching the pinned Kitware cmake 3.31.8 into the provider cache tools/" >&2; bootstrap_cmake && export PATH="$TOOLS_DIR/cmake-3.31.8/CMake.app/Contents/bin:$PATH"; }
command -v pkg-config >/dev/null 2>&1 || { echo "export provider: no pkg-config on PATH; building pinned pkgconf 2.3.0 into the provider cache tools/" >&2; bootstrap_pkg_config && export PATH="$TOOLS_DIR/pkgconf-inst/bin:$PATH"; }
command -v nasm >/dev/null 2>&1 || { echo "export provider: no nasm on PATH; fetching the pinned nasm 2.16.03 into the provider cache tools/" >&2; bootstrap_nasm && export PATH="$TOOLS_DIR/nasm-2.16.03:$PATH"; }
missing=""; for t in cmake pkg-config nasm; do command -v "$t" >/dev/null 2>&1 || missing="$missing $t"; done
if [ -n "$missing" ]; then echo "export provider NOT BUILT: could not get:$missing (pinned bootstrap failed; a manual install also works: brew install cmake pkg-config. Nothing outside the provider cache was changed). Building without the provider." >&2; exit 0; fi
cleanup() { [ -n "${WATCH:-}" ] && kill "$WATCH" 2>/dev/null; rm -rf "$WORK"; }
trap cleanup EXIT
trap 'stage="$(grep "^== STAGE " "$LOG" 2>/dev/null | tail -1 | sed "s/^== STAGE //")"; if grep -q "^SIZE CAP" "$LOG" 2>/dev/null; then echo "export provider STOPPED: the build directory passed 2500 MB (stage: $stage). Building without the provider." >&2; else echo "export provider STOPPED from outside: the 20 minute update cap or a stop signal (stage: $stage). Building without the provider." >&2; fi; exit 0' TERM
# size watchdog: stops the whole step when the build directory passes 2500 MB
( while sleep 10; do kb=$(du -sk "$WORK" "$PREFIX.partial" 2>/dev/null | awk '{s+=$1} END{print s+0}'); [ "$kb" -le 2560000 ] || { echo "SIZE CAP: build directory passed 2500 MB, stopping" >> "$LOG"; pkill -TERM -P $$ 2>/dev/null; kill -TERM $$ 2>/dev/null; exit 0; }; done ) & WATCH=$!
rm -rf "$PREFIX.partial"
/bin/bash "$RECIPE" "$WORK" "$PREFIX.partial" >> "$LOG" 2>&1
rc=$?
stage=$(grep '^== STAGE ' "$LOG" | tail -1 | sed 's/^== STAGE //'); [ -n "$stage" ] || stage="before the first stage (download or checksum)"
fail() {
    printf '%s\n' "stage: $stage ($1)" > "$FAILED"
    rm -rf "$PREFIX.partial"
    echo "failed $KEY $stage ($1)" > "$STATE" 2>/dev/null || true
    # A red recipe must not take a working provider down with it. The previous key's directory is still on disk
    # (prune_old keeps one), so the fallback hands export the provider that already worked and says so in one
    # line the owner's diag package carries. Without one, this is the old behaviour: build without the provider.
    fb="$(fallback_prefix)"
    if [ -n "${fb:-}" ]; then
        echo "provider build for $KEY failed, falling back to $(basename "$fb")" >&2
        echo "fallback $KEY $(basename "$fb") $stage ($1)" > "$STATE" 2>/dev/null || true
        echo "export provider: the new recipe failed at stage: $stage ($1), so export keeps the provider that already worked ($(basename "$fb")). Log: $LOG, last lines:" >&2
        tail -n 25 "$LOG" | sed 's/^/    /' >&2
        emit_prefix "$fb"
        exit 0
    fi
    echo "export provider FAILED at stage: $stage ($1) and no earlier provider is on disk. Building without the provider. Log: $LOG, last lines:" >&2
    tail -n 25 "$LOG" | sed 's/^/    /' >&2
    exit 0
}
[ "$rc" = 0 ] || fail "exit code $rc"
grep -q '^SIZE CAP' "$LOG" && fail "size cap"
mb=$(du -sm "$PREFIX.partial" 2>/dev/null | awk '{print $1}'); mb=${mb:-0}; [ -d "$PREFIX.partial" ] || fail "the recipe ended without a result directory"
[ "$mb" -le 700 ] || fail "result is ${mb} MB, over the 700 MB cap"
mv "$PREFIX.partial" "$PREFIX" && touch "$PREFIX/.complete" || fail "could not move the result into place"
# The stamp is written LAST and only here, after the result is in place: a failed or interrupted build leaves none, so the
# next update rebuilds instead of reusing a half-written prefix.
write_stamp || fail "could not write the provider stamp"
echo "ok $KEY rebuilt" > "$STATE" 2>/dev/null || true
prune_old
echo "provider: rebuilt reason=$REASON $(( $(date +%s) - PROVIDER_T0 ))s ($KEY8, ${mb} MB kept)" >&2
# The four conditions the recipe exists for, printed as one block so the owner's diag package carries the
# answer instead of a claim: whether the hardware encoder is in this ffmpeg, whether x265 assembled, whether
# x264 assembled, and how long the build took. Measured from the binaries that were just built.
{
    echo "provider: conditions key=$KEY8"
    enc="$("$PREFIX/bin/ffmpeg" -hide_banner -encoders 2>/dev/null | grep -c 'hevc_videotoolbox')"
    echo "provider:   ffmpeg hevc_videotoolbox encoders=$enc"
    x265line="$("$PREFIX/bin/x265" --version 2>/dev/null | head -1)"
    echo "provider:   x265 version line: ${x265line:-<no x265 binary>} (noasm=$(printf '%s' "$x265line" | grep -c 'noasm'))"
    x264line="$("$PREFIX/bin/x264" --version 2>/dev/null | head -1)"
    echo "provider:   x264 version line: ${x264line:-<no x264 binary>}"
    echo "provider:   build seconds: $(( $(date +%s) - PROVIDER_T0 ))"
} >&2 2>&1
emit
