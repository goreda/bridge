# Rig release point in force

The rig (`rig/swift-check`) is pinned at one release point, per rule 158. Rows for its files name this commit; they are
not re-pointed per rig commit, only when the rig makes a new release and the desk records the new point here.

| what | value |
| --- | --- |
| release point | `393251f23` - "rig: every per-file result carries its module's status, so a file is never called built by association" |
| recorded | 2026-12-20 23:50 +03 |
| why this commit | it is the last rig change before the freeze; the four files the rig checks are clean and the rig was told to stop growing |
| rows pinned to it | `rig/swift-check/README.md`, `rig/swift-check/run.sh` (re-pointed 2026-12-20T23:49:47+03:00, placed_at untouched) |

When the rig ships again, the new commit goes in this table and the rows move once, to the new point. A commit inside a
release is not a pin: the unit of verification is the release, because one release is one meaningful state of the checker.

## Open item, queued 2026-12-22 22:07: one stub set instead of two

The rig now carries two stub sets: `rig/swift-check/stubs` (the default) and `rig/swift-check/stubs-e` (the set that
makes one app-target file measure clean with no baseline). One set is the right end state, and getting there is a
measurement, not a merge: merge the two, then prove nothing lost per module, with the declaration counts before and
after - because set e is not a superset, and three modules carry fewer declarations than the default set today
(Vision, ScreenCaptureKit, CoreGraphics; the full table is `rig/swift-check/stubs-e/SET-E-DELTA.txt`). Until that
measurement exists, both sets stay, every run names the one it measured in its provenance line, and the delta table is
the record that stops someone simplifying the two into one by hand.
