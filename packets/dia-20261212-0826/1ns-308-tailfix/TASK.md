card=8  base=601fb416  lines=478  sites=1  tree=41d94775  revision=r4  status=tailfix

# Card 8 (tail fix): `decodeLookOutcome` read the tail pointer after the C buffer was gone

`Sources/GorAVPlaybackCore/PhotonAdmission.swift` as landed at `41d94775`: 478 lines, blob `601fb416...`,
content sha256 `601fb416e365fd9df2a92ead20bd90f7ae6a4b3bef70bf3a49f865cb349f2160`, 478 lines.

The landed body allocated an `UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>`, handed it to `strtod` inside
`withCString`, and then read `end.pointee` and `tail.pointee` **after** the closure returned. The C buffer is
freed at that point, so the tail text was gone: `decodeLookOutcome(schema + "\n1.5x\n")` answered
`.failure(.trailingGarbage(""))`, not `.trailingGarbage("x")`. The refusal was right, the diagnosis was empty.

```
hunks=1 added=7 removed=6 outside_region=0  (numstat from the applied file, git diff --no-index)
patched_sha256 0dde498fb5c2235216313d8557a00433bcd2c252b0e305ac0a1c46d030b5ebae  lines=479
```

## Measured

- `swiftc -typecheck`: 0 errors.
- `files/LOOK-tests.swift`: **ALL_CHECKS_PASS n=12**, including D6 `tail == "x"`.
