# W-gdb-028 frame-lease adversarial vector pack
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-028

```packet-json
{
  "packet_id": "W-gdb-028",
  "writer": "gdb",
  "code_owner": "gdb integrator (gorav lane)",
  "product_repo": "goreda/gorav",
  "product_sha": "8786bfe3e5482a891dda15248b107e50fab52463",
  "touched_files": [
    {
      "path": "Sources/GorAVNativeProbeKit/LeaseTable.swift",
      "excerpt_block": "source1"
    },
    {
      "path": "Sources/GorAVNativeProbeKit/LeaseTable.swift",
      "excerpt_block": "source1_1"
    },
    {
      "path": "Sources/GorAVNativeProbeKit/LeaseTable.swift",
      "excerpt_block": "source1_2"
    }
  ],
  "interface": {
    "signatures": "acquire(handle: UInt64, bytes: Int, owner: Owner) -> Bool; transfer(handle:to:) -> Bool; release(handle:) -> Bool; entry(handle:) -> Entry?; leakedHandles() -> [UInt64]",
    "types": "Entry { handle: UInt64, bytes: Int, owner: Owner }; fence-after-release witness = release returning false; cross-plane stale writes: RTEvent.Kind.staleFenced",
    "ownership_lifetime": "the table itself; budget counts outstanding bytes; double-release returns false and mutates nothing",
    "caller": "lease vector runner",
    "callee": "LeaseTable acquire/transfer/release + Entry/Owner + RTEvent.staleFenced (pinned below)"
  },
  "test": {
    "command": "swift run frame-lease-vector-tests && swift run frame-lease-tests && swift run frame-tap-tests",
    "expected": "exit 0 for all three suites. 'frame-lease-vector-tests: 6 PASS, 0 FAIL (1 seeded negative caught)' - rows V1-V6 replay declarative vector expectations (hook order, counters, typed refusals incl. overflowBlockedByPins, alreadyReleased double-release, staleGeneration, storeClosed) against the real FrameLeaseStore, and the flipped V7 row must be caught and printed by the harness, never counted green. 'frame-lease-tests: all checks passed' and the frame-tap-tests final line stay green (pre-existing suites, unchanged product bytes attested inline). NOTE: the new vector target is packet-authored (rf2) plus a Package.swift wiring diff (rf3); product suite sources are byte-exact at the pin.",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "kits/lease-vectors/"
    ],
    "return_form": "full-files"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/frame-lease-tests/main.swift",
        "block": "rf0"
      },
      {
        "path": "Sources/frame-tap-tests/main.swift",
        "block": "rf1"
      },
      {
        "path": "Sources/frame-lease-vector-tests/main.swift",
        "block": "rf2"
      },
      {
        "path": "Package.swift",
        "block": "rf3"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "8786bfe3e5482a891dda15248b107e50fab52463",
    "command": "swift run frame-lease-vector-tests && swift run frame-lease-tests && swift run frame-tap-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T23:30:09.003404+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "0 FAIL",
    "inline_files": [
      {
        "path": "Sources/frame-lease-tests/main.swift",
        "block": "rf0",
        "sha256": "b5d009925cebb7bb9d3dd963d39fcdf2d31701603ab63d172a2cc76cdfb0acb1"
      },
      {
        "path": "Sources/frame-tap-tests/main.swift",
        "block": "rf1",
        "sha256": "31ec5a662044b7ab5ea70c4be82a3f17ec98df4fa0080fe5be4067de08bb828a"
      },
      {
        "path": "Sources/frame-lease-vector-tests/main.swift",
        "block": "rf2",
        "sha256": "bcf4d6eb8e027d60e479a3784518178f18683763c6bcda524995708639cc1480"
      },
      {
        "path": "Package.swift",
        "block": "rf3",
        "sha256": "014955efd15f6d4de429d3bbb84d6471855a3c45a3cc9a58c3d9ad9d83120b76"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "4c14e30c0edcb77af09db096d67700650c70830ab4911e7161d0590eb5ba2626",
    "last_5_lines": [
      "[5/8] Wrapping AST for frame-tap-tests for debugging",
      "[6/8] Write Objects.LinkFileList",
      "[7/8] Linking frame-tap-tests",
      "Build of product 'frame-tap-tests' complete! (1.13s)",
      "frame-tap-tests: 20 PASS, 0 FAIL"
    ],
    "receipt_sha256": "f7041eaf7e076aa1622888b1b243492a5f47c121990484bcf4a2b5d629e09b61"
  }
}
```

## problem (what fails for the user)
decoded-frame leases/fences (LeaseTable and the tap bridge) guard pixel lifetime; eviction-while-pinned or fence-after-release regressions ship as corrupt frames or use-after-release crashes, and current coverage is linear happy-path heavy.

## reproducer
- repo: goreda/gorav @ 8786bfe3e5482a891dda15248b107e50fab52463 (branch main).
- real source: Sources/GorAVNativeProbeKit/LeaseTable.swift (sha256 abdc3c43; first 60 lines below); frame-lease-tests + frame-tap-tests suites (Linux PASS at the pin per STATUS.md).
- real test command: swift run frame-lease-tests + swift run frame-tap-tests stay green.

## expected behaviour
a portable model plus adversarial vectors: retain/release ordering, eviction while pinned, readback during eviction release, fence-after-release detection, owner-hook re-entry; vectors assert exact lease counts and typed fence violations.

## exact call site and interface
LeaseTable's lease/fence vocabulary (pinned excerpt); model + vectors are the deliverable.

## pinned ABI decisions (integrator, 2026-11-15; the fence API)
LeaseTable (excerpt above) is the lease half of the fence ledger; the fence vocabulary at the pin:
- acquire(handle: UInt64, bytes: Int, owner: Owner) -> Bool - false = budget/duplicate refusal, typed
- transfer(handle: UInt64, to: Owner) -> Bool
- release(handle: UInt64) -> Bool - release of an unknown/already-released handle returns false: THAT is the typed fence-after-release witness
- entry(handle:) -> Entry?, outstandingCount, currentOutstandingBytes, maxOutstandingBytes (budget), removeAll(), leakedHandles() -> [UInt64]
- Entry { handle: UInt64, bytes: Int, owner: Owner }; Owner enum per the excerpt
- cross-plane stale writes ride RTEvent.Kind.staleFenced (SPSC.swift, same pin)
vectors assert: exact outstanding counts/bytes per op sequence; double-release returns false and mutates nothing; eviction-while-pinned is impossible (budget counts outstanding bytes); leakedHandles() names every survivor of a teardown without removeAll().

## behaviour that must not change
existing lease/tap checks stay green; deterministic; no GPU, no pixels.

## acceptance test (from the product repo)
vectors replay green against the pinned lease logic; a seeded fence-after-release is caught (negative control shown).

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVNativeProbeKit/LeaseTable.swift (sha256 abdc3c43, lines 1-46 of 83)
```swift id=source1
[product source removed 2026-12-25: 43 lines of product code; BLOCK 2536(a)]
```

### Sources/GorAVNativeProbeKit/LeaseTable.swift (sha256 abdc3c43, lines 48-54 of 83)
```swift id=source1_1
    @discardableResult public func transfer(handle: UInt64, to owner: Owner) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard var e = entries[handle] else { return false }
        e.owner = owner; entries[handle] = e
        return true
    }

```

### Sources/GorAVNativeProbeKit/LeaseTable.swift (sha256 abdc3c43, lines 56-60 of 83)
```swift id=source1_2
    @discardableResult public func release(handle: UInt64) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard let e = entries.removeValue(forKey: handle) else { return false }
        outstandingBytes -= e.bytes
        return true
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"ops":[{"acquire":{"h":1,"bytes":4096,"owner":"display"}},{"release":{"h":1}},{"release":{"h":1},"expect":false},{"teardown":{}}],"expect":{"outstandingCount":0,"leakedHandles":[]}}
```





[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```text id=rf1
[product source removed 2026-12-25: 48 lines of product code; BLOCK 2536(a)]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```text id=rf3
[product source removed 2026-12-25: 209 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
[product source removed 2026-12-25: 2406 lines of product code; BLOCK 2536(a)]
```
