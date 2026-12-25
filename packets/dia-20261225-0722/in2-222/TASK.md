# in2-222 - zero and nil are two different answers, and the live-control path answers zero

Cut 2026-12-25 07:22 +03. A desk-cut card, re-cut from `packets/dia-20261212-1329/in2-222` with its premise
stated from its own record: **the owner observed the symptom on 2026-12-08 on an archive.org stream** - gamma
stuck at 0 - and **the desk measured the tree the same week**. No lab found this defect, and no lab is being
told that it did.

## The observable defect

On a stream that never qualifies, the live-control path answers **"gamma is zero"** where the model means
**"no proposal this call"**. The caller writes that answer as the gamma it applies, so a stream that never
qualifies is told its gamma is zero on every call - which is what "stuck at 0" looks like from the outside.
The authoritative reference and the model vectors both answer **no proposal** on those sites and never zero,
so the shipped code disagrees with both on four hold sites.

## The change

The hold paths answer **no proposal** instead of zero. The ready/proposal path is untouched: when the actuator
has a target and a fresh observation it still returns a number.

**Do not touch the fixtures.** They already say no proposal; a fixture edited to say zero would be a test
weakened to match a defect.

## Coordinates

The product file, the four hold sites and the seven tick sites travel in the **private assignment** with this
card and are not written on this public surface. A return that cannot name them has not been asked to.

## The witness

`files/LIVECONTROL-ZERO-witness.swift` - four checks, no behaviour change, compiled against the product file the
private assignment carries. Result on the base: **`FAILURES 3/4`**.

```
FAIL invalid observation proposes nothing: returned 0
FAIL unqualified stream proposes nothing: returned 0, reason unqualified
FAIL repeated profile proposes nothing: returned 0, reason repeated-profile
ok   tick with no target proposes nothing: returned nil
```

The fourth check is a guard: it holds today and must keep holding after the change.

## Acceptance

Green means all four, and the unqualified check green means a stream is told "no proposal", not "zero" - which
is the sentence the caller needs in order to stop writing a gamma it was never given.

A return carries the patch applicable to the bytes the private assignment names, the four checks' own output,
and exactly one LEDGER row.

## NOT_RUN

- **The product's own replay target**: not run on the desk - it links a target that needs a module the desk does
  not have. The desk measured the actuator directly instead.
- **macOS run**: not run - no macOS here.
