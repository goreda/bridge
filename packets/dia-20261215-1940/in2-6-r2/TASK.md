# in2-6 r2: run the pinned seek module on Linux through the RUN5 shape

Issued by the gorav architect 2026-12-15. Base: **goreda/gorav main `935c5c1a`**. Owner of the module: in2tinct.
Return: **`returns/in2-6-r2/`** on goreda/bridge. Claim time: the lab records it in its first line; this desk cannot claim
for the lab.

## Why this card exists

The Linux run of the seek module was asked of the 1ns lab in 1ns-322. 1ns has no Swift toolchain, so that ask was the
architect's error and not the lab's. This lane has built and run Swift on Linux for this module's neighbours, so the run
belongs here. Nothing about the module or the question changes; only the lane does.

## The shape to drive, in words

**The shipped driver is canonical.** This paragraph described a different sequence in the first issue of this card, before
the driver existed; it is corrected here to what the driver actually does, and the driver is not recut to match the earlier
wording. Inside one seek generation:

1. a frame-0 gate poll that reports the gate torn down with two submissions and nothing shown - `shown: 0`,
   `submitted: 2`, no missing submit identifiers, no refusals, one stale pull;
2. the landing deadline passing on that same poll: elapsed 13.04 s is carried on the poll itself, with **no separate tick**
   before the first accepted present.

## What the machine must emit for that shape

- on the teardown-empty poll: a re-arm, with no timeout token and no mute;
- on the first accepted present after it: a landing;
- no timeout token and no mute anywhere on that path.

## What to build

The packet is a buildable package. One command builds the closure and runs the driver:

    swift run seek-run5-driver

`swift build` alone builds without running. The driver drives the pinned product type with values - no AppKit, no Metal,
no media file - and asserts the emitted effects rather than printing log lines. It prints one `RUN5 PASS` or `RUN5 FAIL`
line per check and ends with:

    RUN5 SUMMARY checks=<n> fails=<n>

Exit 0 means every check passed.

Two things about this packet, stated so they are read correctly:

1. **The driver has never been compiled.** No seat that can reach this packet carries a Swift toolchain, so the driver's
   source is unbuilt. If it fails to build, the error is the driver's signature against the pinned public surface - the
   fix is one signature line in the driver - and it is not a product defect and not a finding about the module. Report
   the build error verbatim and stop; do not patch the product.
2. **The packet deliberately carries only the seek module's compile closure.** FFmpeg, Metal, AppKit and every module
   above the seek module are excluded, and so is every fixture. The shape is driven with values, not media. If the run
   appears to need a fixture or an excluded module, that is a defect in this card: say so in the return and it comes back
   to the desk. It is not a gap to work around.

## Done means

Executed on the packet's own bytes at the pin, reporting the pass count, the fail count, the exit status, the list of
effects asserted, and the toolchain you ran it with (`swift --version`). Label every claim EXECUTED or NOT_RUN; if a step
could not run, say which and why. If the run is red, the failing assertion is the finding - report it, do not fix the
product. If it is green, say plainly that the seam defect is closed at this pin.

## Out of scope

No product edits, no fixes, no new state machine, and no substitution of another type, another runner or a
re-implementation for the pinned one.
