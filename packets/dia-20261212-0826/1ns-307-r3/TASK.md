card=3  base=d1fb6851  lines=1828  sites=2  tree=41d94775  revision=r3  status=remainder

# Card 3 r3 (remainder): `ticketDead`, and two `retryable` values that contradict the table

Delta against the lane file as landed (`41d94775`): 1,828 lines, blob `d1fb6851941969cf088b99bd9c09eb3e710229ad`,
content sha256 `7c6eba529b65659896c036d5d22b585d9aa77bec06744b9d1c09c21b55f6cafe`. The base copy beside the patch is the
exact byte record the delta was cut against, not something to install.

```
hunks=1 added=21 removed=2 outside_region=0  (numstat from the applied file, git diff --no-index)
patched_sha256 8d6836e72db9affa080039cde90a14de1b38e212267cfecda83c43e500780c10  lines=1847
```

## Hunk map (card asked for 3; measured 1 in the product file)

| site | hunk |
|---|---|
| `FrameCommitRefusal.ticketDead` (new) | 1 (with the next row: the two sites are 6 lines apart, so one hunk) |
| `retryable` at `:492`: `cancelled` and `permitRefused` become `false` | 1 (same hunk) |
| the two-field test | delivered as `files/COMMIT-tests.swift`, not a product patch |

No path is missing: the declaration and the `retryable` table are adjacent in the same enum, so one hunk carries
both. `Error` conformance was already applied at `41d94775`; this delta does not touch the conformance list.

## Measured in the desk's box (Swift 6.2.1, ubuntu 22.04)

- `swiftc -typecheck` over `GorAVPlaybackCore` (102 files + `CaptureStats/`): **0 errors**.
- `files/COMMIT-tests.swift` against the patched module: **ALL_CHECKS_PASS n=13**.
- `patch -p1 --dry-run` on the base copy: OK; applied sha256 equals the declared value above.
