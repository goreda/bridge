#!/bin/bash
# Builds the static GPL export provider (FFmpeg 7.1 + x264 8-bit + x265 10-bit, narrow) for macOS and prints the exact GOR_EXPORT_* environment for `swift build`.
# NOT_RUN: written from the measured Linux provider (record D: tar sha256 pins and the avcodec configuration string read from the linked build); the first Mac run decides it.
# Licence: --enable-gpl with libx264/libx265 makes the linked app GPL-2.0+ (see the architect note); this script only builds, it releases nothing.
#
#   tools/build-export-provider-macos.sh <work-dir> <prefix>
#   eval "$(tools/build-export-provider-macos.sh --print-env <prefix>)"        # sets GOR_EXPORT_PREFIX / GOR_EXPORT_LINK
#   swift build -c release                                                      # Package.swift verifies the link line byte for byte
#   python3 tools/package_render_stack.py --app <signed gor.app> --project <project> --layout release --commit <sha40>
set -euo pipefail
export MACOSX_DEPLOYMENT_TARGET=13.0
LIBS_SYSTEM="-lm -lz -lc++ -lpthread"      # must equal providerSystemLibs for macOS in Package.swift
link_line() { local l="$1/lib"; echo "$l/libavformat.a $l/libavcodec.a $l/libx264.a $l/libx265.a $l/libswscale.a $l/libswresample.a $l/libavutil.a $LIBS_SYSTEM"; }
if [ "${1:-}" = "--print-env" ]; then P="$(cd "$2" && pwd)"; echo "export GOR_EXPORT_PREFIX='$P'"; echo "export GOR_EXPORT_LINK='$(link_line "$P")'"; exit 0; fi
WORK="$1"; PREFIX="$2"; mkdir -p "$WORK" "$PREFIX"; WORK="$(cd "$WORK" && pwd)"; PREFIX="$(cd "$PREFIX" && pwd)"
fetch() {  # url sha256 file : download once, verify, refuse on mismatch
  [ -f "$WORK/$3" ] || curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 20 "$1" -o "$WORK/$3"
  echo "$2  $WORK/$3" | shasum -a 256 -c - >/dev/null || { echo "sha256 mismatch for $3" >&2; exit 1; }
}
echo "== STAGE download and verify sources"
fetch https://ffmpeg.org/releases/ffmpeg-7.1.tar.xz 40973d44970dbc83ef302b0609f2e74982be2d85916dd2ee7472d30678a7abe6 ffmpeg-7.1.tar.xz
fetch https://code.videolan.org/videolan/x264/-/archive/0480cb05fa188d37ae87e8f4fd8f1aea3711f7ee/x264-0480cb05fa188d37ae87e8f4fd8f1aea3711f7ee.tar.bz2 f05c59f2e83d494c36307025dca2d3afc6b4d185f3a3453d06cc4fecd7094057 x264.tar.bz2
fetch https://download.videolan.org/pub/videolan/x265/x265_3.6.tar.gz 663531f341c5389f460d730e62e10a4fcca3428ca2ca109693867bc5fe2e2807 x265_3.6.tar.gz
for t in ffmpeg-7.1.tar.xz x264.tar.bz2 x265_3.6.tar.gz; do tar -C "$WORK" -xf "$WORK/$t"; done
# x265 3.6 sets CMP0025/CMP0054 to OLD and declares cmake_minimum_required 2.8.8. CMake 4 rejects both (OLD policies are removed, minimum < 3.5 is an error), and
# CMAKE_POLICY_VERSION_MINIMUM only covers the minimum. Patch the four lines; the Clang test keeps matching Apple's Clang (AppleClang) with MATCHES.
X265_CML="$WORK/x265_3.6/source/CMakeLists.txt"
sed -i.orig -e 's/cmake_policy(SET CMP0025 OLD)/cmake_policy(SET CMP0025 NEW)/' -e 's/cmake_policy(SET CMP0054 OLD)/cmake_policy(SET CMP0054 NEW)/' \
  -e 's/cmake_minimum_required (VERSION 2\.8\.8)/cmake_minimum_required (VERSION 3.5)/' -e 's/if(${CMAKE_CXX_COMPILER_ID} STREQUAL "Clang")/if("${CMAKE_CXX_COMPILER_ID}" MATCHES "Clang")/' "$X265_CML"
sed -i.orig 's/cmake_minimum_required (VERSION 2\.8\.11)/cmake_minimum_required (VERSION 3.5)/' "$WORK/x265_3.6/source/dynamicHDR10/CMakeLists.txt"
grep -q 'CMP0025 NEW' "$X265_CML" && grep -q 'CMP0054 NEW' "$X265_CML" && grep -q 'VERSION 3.5' "$X265_CML" && grep -q 'MATCHES "Clang"' "$X265_CML" || { echo "x265 CMakeLists patch did not apply (source layout changed)" >&2; exit 1; }
echo "== STAGE x264"
# x264: 8-bit, static, no CLI, asm ON (measured 2026-12-19 at 1920x1040, preset slow, tune grain: 74.5 ms/frame with asm
# vs 227.5 ms/frame without, 3.1x; x265 3.6 on the same clip: 1651.5 vs 3691 ms/frame, 2.2x). nasm 2.16.03 comes
# from tools/ensure-export-provider.sh bootstrap_nasm (line 142), which runs before this recipe and puts it first on PATH.
( cd "$WORK"/x264-0480cb05* && ./configure --prefix="$PREFIX" --enable-static --disable-cli --bit-depth=8 --enable-pic --enable-asm && make -j"$(sysctl -n hw.ncpu)" && make install )
echo "== STAGE x265"
# x265 3.6: 10-bit only, static, no CLI, asm ON (-DENABLE_ASSEMBLY=ON, below): the measured provider said
# "noasm 10bit" and x265 assembles at 1651.5 ms/frame against 3691 ms/frame without (2026-12-19, 1920x1040,
# -preset slow -tune grain), so a build that loses asm is caught by the check in STAGE verify. nasm 2.16.03
# comes from ensure-export-provider.sh bootstrap_nasm (line 142) before this recipe runs. CMAKE_POLICY_VERSION_MINIMUM
# lets cmake >= 4 read x265 3.6's old minimum.
( mkdir -p "$WORK/x265-build" && cd "$WORK/x265-build" && cmake "$WORK"/x265_3.6/source -DCMAKE_INSTALL_PREFIX="$PREFIX" -DCMAKE_BUILD_TYPE=Release -DENABLE_SHARED=OFF -DENABLE_CLI=OFF \
    -DHIGH_BIT_DEPTH=ON -DMAIN12=OFF -DENABLE_ASSEMBLY=ON -DCMAKE_OSX_DEPLOYMENT_TARGET=13.0 -DCMAKE_POLICY_VERSION_MINIMUM=3.5 && make -j"$(sysctl -n hw.ncpu)" && make install )
echo "== STAGE FFmpeg 7.1"
# FFmpeg 7.1: the avcodec configuration of the measured provider, minus the Linux-only parts (--disable-x86asm, --extra-libs=-lstdc++ becomes -lc++), same encoder/muxer set. Reading side widened 2026-11-30 (owner run 22:58, avi source: "source pts plan: cannot open output: Invalid data found when processing input"; owner ruling: export must take every media type the player plays): every demuxer, decoder, parser and bitstream filter FFmpeg 7.1 builds without external libraries (--disable-autodetect stays), so the source pts plan and the stream copy open any container; encoders stay libx264/libx265, muxers stay mp4/mov/matroska. A changed recipe changes the provider key, so ensure-export-provider.sh rebuilds it on the next update.
export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig"
# --disable-everything does not merely set a default: configure UNSETS every component list at the point it
# reads the flag (ffmpeg-7.1/configure:4373-4375, `map 'eval unset ${$(toupper ${v%s})_LIST}'`), so an enable
# written BEFORE it is erased. That is why the measured provider reported encoders x264,x265 and no
# videotoolbox although this recipe asked for it: --enable-videotoolbox and --enable-encoder=hevc_videotoolbox
# sat on the wrong side of --disable-everything. Every component enable now comes after it, the way
# libx264/libx265 already did.
( cd "$WORK/ffmpeg-7.1" && ./configure --prefix="$PREFIX" --disable-doc --enable-ffprobe --disable-ffmpeg --disable-ffplay --disable-autodetect --disable-everything \
    --enable-videotoolbox --enable-encoder=hevc_videotoolbox \
    --enable-static --disable-shared --enable-pic --enable-gpl --enable-libx264 --enable-libx265 --enable-encoder=libx264 --enable-encoder=libx265 --enable-decoders --enable-parsers --enable-bsfs \
    --enable-muxer=mp4 --enable-muxer=mov --enable-muxer=matroska --enable-demuxers --enable-protocol=file --enable-avcodec --enable-avformat --enable-avutil \
    --enable-swscale --enable-swresample --pkg-config-flags=--static --extra-libs=-lc++ \
    --extra-cflags="-mmacosx-version-min=13.0" --extra-ldflags="-mmacosx-version-min=13.0" && make -j"$(sysctl -n hw.ncpu)" && make install )
echo "== STAGE verify the two conditions this recipe exists for"
# A flag that was erased by --disable-everything, or a cmake that silently dropped asm, must not become the
# provider: the whole point of this build is the hardware encoder and an assembled x265.
"$PREFIX/bin/ffmpeg" -hide_banner -encoders 2>/dev/null | grep -q 'hevc_videotoolbox' \
    || { echo "hevc_videotoolbox encoder is missing from the built ffmpeg: --enable-encoder=hevc_videotoolbox must come after --disable-everything, and VideoToolbox must be detected" >&2; exit 1; }
if command -v strings >/dev/null 2>&1; then
    strings "$PREFIX/lib/libx265.a" 2>/dev/null | grep -q 'noasm' \
        && { echo "x265 was built without assembly (its build info says noasm): nasm must be first on PATH before cmake runs" >&2; exit 1; }
fi
# The expected output hash of the two built rows in architecture/vendor-manifest.tsv (ffmpeg/bin/ffmpeg and
# ffmpeg/bin/ffprobe) is these two numbers: the manifest says "unhashed" until a build prints them, and this
# is the build that prints them. Nothing writes them back automatically; they are copied into the rows by hand.
shasum -a 256 "$PREFIX/bin/ffmpeg" "$PREFIX/bin/ffprobe"
echo "== STAGE verify archives"
# Evidence log: archives present, no shared libraries that could shadow them, the link line Package.swift will demand.
for a in avformat avcodec x264 x265 swscale swresample avutil; do test -f "$PREFIX/lib/lib$a.a" || { echo "missing lib$a.a" >&2; exit 1; }; shasum -a 256 "$PREFIX/lib/lib$a.a"; done
ls "$PREFIX/lib" | grep -E '\.(dylib|so)' && { echo "shared libraries in the prefix would shadow the static archives" >&2; exit 1; } || true
for a in avformat avcodec x264 x265 swscale swresample avutil; do lipo -info "$PREFIX/lib/lib$a.a" || true; done
echo "GOR_EXPORT_PREFIX=$PREFIX"; echo "GOR_EXPORT_LINK=$(link_line "$PREFIX")"
