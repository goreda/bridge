# report-hls-vod-refusals

Project: gorav. Kind: review.
Base: gorav ac632b0278e7cb337b7882f6842d60e152d3e704

Repository: `goreda/gorav`, main, at `ac632b0278e7cb337b7882f6842d60e152d3e704`.

**Plan number: not assigned.** The line this card carries is: "plan number not assigned - the plan could not be read".

**What is measured here is a source fact, not a compile.** Nothing in this card is built or run: no `swiftc`, no `swift build`, no
manifest change, no witness. An earlier cut asked a lab to compile a witness and run it; the lab has no product tree and cannot build
the module graph, so that shape was withdrawn.

**Scope: read-only, two files.** The lab reads `the product file` and
`the product file` at the base above and reports one line per fact.

**The facts, from the desk's own read of `goreda/gorav main` at the base commit (06:23 +0300).**

| fact | where |
| --- | --- |
| the refusal vocabulary | `HLSVODSource.swift:10-11` `badURL, invalidText, unsupportedFeature, emptyPlaylist` / `responseTooLarge, totalTooLarge, httpStatus(Int), unsafeRedirect` |
| a `BYTERANGE` segment line is refused | `:92` `#EXT-X-BYTERANGE` -> `unsupportedFeature` |
| a `KEY` whose `METHOD` is not `NONE` is refused | `:90` |
| a `MAP` carrying `BYTERANGE` is refused | `:95` |
| an empty playlist is refused | `:85` |
| the size ceiling | `:110` `totalTooLarge` |
| the playlist counts failures and fails at the ceiling | `LabHLSPlaylist.swift:341-342`, `failures > maxFailures` sets `state = "failed"` and answers nil |
| a successful update resets the counter | `:317` `failures = 0` |

The two files are 190 lines / 11601 bytes (sha256 `7c9d5553...`) and 362 lines / 16870 bytes (sha256 `e1a19f495d...`) at this base;
the packet carries both whole.

## What the report must contain

One line per fact: confirmed with line numbers, or not present, or NOT_RUN with the reason; plus the sha256 of each file read,
checked against the pins.

## What it must not do

No patch, no edit, no build, no launcher, no witness. Nothing is compiled.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
