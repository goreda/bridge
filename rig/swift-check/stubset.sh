#!/usr/bin/env bash
# stubset.sh: build the canonical stub set a gate points at, and print its path.
#
#   ./stubset.sh [DIR]           DIR defaults to $RIG_STUB_MODULES, then <here>/.stubmod
#
# Why a command and not a checked-in directory: the set is compiled from stubs/, so it is
# an artefact of this source tree, not a second copy of it. A gate that points at a copy
# nobody regenerates measures a set that drifts from the one this rig proves against -
# exactly the two-stub-sets failure. If DIR is absent, a gate must say
# "stub set missing, build it: rig/swift-check/stubset.sh" and refuse; it must never read
# an empty directory and report NOT_RUN as if it had measured something.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
DEST="${1:-${RIG_STUB_MODULES:-$HERE/.stubmod}}"
SWIFT_HOME="${SWIFT_HOME:-$HOME/.swift-check/swift-6.0.3-RELEASE-ubuntu22.04}"
if [ ! -x "$SWIFT_HOME/usr/bin/swiftc" ]; then
  echo "stubset: no toolchain at $SWIFT_HOME; run swift-check/bootstrap.sh first" >&2
  exit 2
fi
exec python3 "$HERE/swiftcheck.py" --manifest /dev/null --swift-home "$SWIFT_HOME" --stub-set "$DEST"
