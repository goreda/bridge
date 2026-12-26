# in2-224 - the proof type already exists once; make it mintable in place, do not declare it again

This card replaces **in2-209**, which is withdrawn (see the queue row). 209 asked for a **new file**
`Sources/GorAVPlaybackCore/ProviderReleaseProof.swift` declaring `public struct ProviderReleaseProof`. The
product already declares that type, so 209 would have been a second declaration of the same public type in the
same module - a redeclaration error, which is what the lab measured.

## What is measured on the tree (pin `7e9446b5`)

`Sources/GorAVPlaybackCore/LifetimeRegistry.swift` - **350 lines, git blob `[product blob]...`** (measured
2026-12-12 14:16):

- `:48` `public struct ProviderReleaseProof: Sendable { internal init() {} }` - the type exists, with an
  **internal** init and no way to produce a value.
- `:317` `public func reclaim(_ token: RegistrationToken, proof: ProviderReleaseProof) -> Bool` - a live
  consumer already takes it.
- `:27` the file's own note: *"reclaim() still requires a ProviderReleaseProof that NOTHING can [produce]"*.

So the type is on a live path and is **unmintable by construction**. That is the defect 209 was reaching for,
and the fix belongs in the declaration that already exists.

## What to change

In `LifetimeRegistry.swift`, **amend the existing declaration** - do not add a file, do not add a second type:

1. give `ProviderReleaseProof` a way to be minted **only** from the full conjunction, e.g.
   `public static func proven(after: ProviderReleaseEvidence) -> Result<ProviderReleaseProof, ProviderReleaseRefusal>`,
   keeping the init non-public so no caller can bypass it;
2. a **named refusal** for every partial conjunction, not a bare `false`.

## The witness

`files/PROOF-MINT-witness.swift` - four checks, reads the shipped file as text, calls no product symbol, so it
compiles against any tree and cannot blind a target. Run:

```
swiftc -O -o /tmp/proof-witness PROOF-MINT-witness.swift && ./proof-witness LifetimeRegistry.swift
```

Desk result on the base: **`FAILURES 1/4`** - `FAIL the type can be minted only by proven(after:)` (missing);
the other three hold today (one declaration, no public init, a live consumer) and must keep holding.

## Acceptance

Green means a caller can obtain a `ProviderReleaseProof` **only** by presenting the full evidence set, and that
every partial set has a name of its own. The type stays in `LifetimeRegistry.swift`; the file count of the
module does not change.

## NOT_RUN

- **Any `GorAVPlaybackCore` target**: not run on the desk - the module needs `GorAVAtomics`. The desk ran the
  text-level witness above. This row covers the product-target build only.
- **macOS run**: not run - no macOS here.
