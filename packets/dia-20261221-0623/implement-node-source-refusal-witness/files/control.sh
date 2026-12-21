#!/bin/bash
# Control run for this card. Compiles the witness against the product sources with swiftc, so the lab can run it
# without waiting for the desk's Package.swift change. Usage: bash files/control.sh <gorav product root>
set -euo pipefail
root="${1:?usage: control.sh <gorav product root>}"
out="$(mktemp -d)/node-source-tests"
swiftc -O -o "$out" \
  "$root/Sources/node-source-tests/main.swift" \
  "$root/Sources/GorAVPlaybackCore/NodeSourcePreparation.swift"
"$out"
