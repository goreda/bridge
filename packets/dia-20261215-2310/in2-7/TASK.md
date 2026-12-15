# in2-7: the demuxer admission table, on Linux

Asked for by the gorav architect in block 2487 (2026-12-15 22:50 +03). Cut by the desk 2026-12-15 22:56 +03, once its
closure packet was in hand and measured.

Base: **goreda/gorav main `dc5a15bbb5b478111b0c6559f69282be7a0a0d38`**, read at 22:53 +03. The packet's sources were cut at
`935c5c1a`; the architect compared the two commits and reports `STATE.md` as the only changed file, so every source byte here
is the same at both. The desk measured the packet's own bytes before this card was cut - 8 files besides the packet README,
34,710 B, every sha256 matching the shipper's list - see `DESK-CHECK.md` beside this card.

Owner of the module: in2tinct. Return: **`returns/in2-7/`** on goreda/bridge. Claim time: the lab records it in its first
line.

## What this card is for

The product refuses some files before a session opens, and the refusal was silent on the owner's machine. The rule that
refuses is an admission rule with a name, and the name is what has to become visible. This card pins the admission decision
as a table so the rule strings are fixed before anything prints them.

## The decision under test

Given a file's stream layout, the policy answers **admit** or **refuse**, and a refusal carries one rule string. The
observable line, once the engine prints it, is:

    [GOR-ENGINE] event=refused rule=<rule> audio0=<codec> streams=<a/v/s counts> file=<basename>

This card asserts the decision and the rule string. It does not assert the HUD line's formatting.

## Vectors, each one a case in the table

Every vector is a value case: container name, video codec name, video / audio / other / subtitle stream counts, and the
audio codec name. Membership of the admitted sets is readable in the packet; this card asserts the decision, not the
membership.

1. one admitted video stream, one audio stream whose codec is admitted, in an admitted container - expect **admit**, and the
   decision names the container and the video codec.
2. two audio streams, the first audio stream's codec admitted, same container and video shape - expect **admit**. The count
   is not the rule; the selected stream's codec is. Pass the first audio stream's codec as the audio codec name, which is
   what the adapter does.
3. two audio streams, the first audio stream's codec outside the admitted set - expect **refuse**, with the same rule string
   the single-audio case gives for that container and codec. Report the string verbatim.
4. one admitted video stream and zero audio streams - expect **admit**. There is no separate audio-less rule: neither audio
   branch fires, and the video guards decide.
5. subtitle streams counted as subtitles (not as other streams) beside one admitted audio stream - expect **admit**; then
   the same shape plus one non-subtitle other stream - expect **refuse**, and the refusal names both the other count and the
   subtitle count.
6. a container name outside the probe's admitted set, with otherwise admitted streams - expect **refuse**, and the refusal
   names the container.

If a vector cannot be built from the packet's own bytes, say so and name what is missing; do not invent a layout.

## What to build

A Linux-only Swift test that drives the admission decision with value inputs - no libav, no ffmpeg, no media file, no
network. It prints one line per vector and ends with:

    ADMISSION pass=<n> fail=<n>

and exits non-zero if any case fails.

The packet's own manifest builds on Linux: `swift build` in the packet root must exit 0, and the packet carries a small
executable that calls the policy three times - run it and report its three lines verbatim. That is the compile and link
proof; the table above is the card.

## Done means

Executed on the packet's own bytes at the pin, reporting: the `swift build` exit status, the three lines from the packet's
own executable, the pass and fail counts, the exit status, the rule string for every refusal case verbatim, and the
toolchain (`swift --version`). Label every claim EXECUTED or NOT_RUN. A rule string you had to guess is a finding about the
card - report it rather than matching the expectation.

## Out of scope

No product edits, no fixes, no changes to the policy itself. The table and its run only.
