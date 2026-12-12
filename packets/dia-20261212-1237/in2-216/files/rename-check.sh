#!/bin/sh
# in2-216 check: the file that carries `IdleState` is named after it, and its bytes did not move.
# Red on the base (the old name still exists), green after the rename.
set -e
BASE_SHA256="1e8ee7879ca8e4e9f8ad3a53201784b8c415099aa493590425f4ded510647e3a"
test ! -e Sources/GorAVPlaybackCore/IdleReading.swift
test -e Sources/GorAVPlaybackCore/IdleState.swift
grep -q 'public enum IdleState' Sources/GorAVPlaybackCore/IdleState.swift
grep -q 'public enum IdleRefusal' Sources/GorAVPlaybackCore/IdleState.swift
grep -q 'public func readIdle' Sources/GorAVPlaybackCore/IdleState.swift
ACTUAL=$(sha256sum Sources/GorAVPlaybackCore/IdleState.swift | cut -d' ' -f1)
test "$ACTUAL" = "$BASE_SHA256"
echo "RENAME_CHECK_PASS $ACTUAL"
