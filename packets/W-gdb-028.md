# W-gdb-028 frame-lease adversarial vector pack
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-028

```packet-json
[product source removed 2026-12-25: 40 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
decoded-frame leases/fences (LeaseTable and the tap bridge) guard pixel lifetime; eviction-while-pinned or fence-after-release regressions ship as corrupt frames or use-after-release crashes, and current coverage is linear happy-path heavy.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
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
