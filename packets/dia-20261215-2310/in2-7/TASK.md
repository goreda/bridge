# in2-7: the DemuxerPolicy admission table, on Linux

Issued by the gorav architect 2026-12-15 23:10. Base: **goreda/gorav main `935c5c1a`**, the same tip the in2-6-r2 packet was
cut on; if main has moved, the packet is re-cut at the new tip before you run, and the card will say so. Owner of the module:
in2tinct. Return: **`returns/in2-7/`** on goreda/bridge. Claim time: the lab records it in its first line.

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

1. single audio stream, codec admitted - expect **admit**.
2. multi-audio, first audio codec admitted - expect **admit**.
3. multi-audio, first audio codec not admitted - expect **refuse** with that rule string.
4. audio-less file - expect the audio-less rule, whatever it is, named exactly.
5. subtitle and attachment streams present alongside audio - expect **admit**, and the counts in the line must reflect them.
6. the owner's own file's stream layout, taken from his `ffprobe` output or from the `[GOR-ENGINE]` line once it exists -
   expect the decision the policy makes, reported with its rule string if it refuses.

If a vector cannot be built from the packet's own bytes, say so and name what is missing; do not invent a layout.

## What to build

A Linux-only Swift test that drives the admission decision with value inputs - no libav, no ffmpeg, no media file, no
network. It prints one line per vector and ends with:

    ADMISSION pass=<n> fail=<n>

and exits non-zero if any case fails.

## Done means

Executed on the packet's own bytes at the pin, reporting: the pass and fail counts, the exit status, the rule string for
every refusal case verbatim, and the toolchain (`swift --version`). Label every claim EXECUTED or NOT_RUN. A rule string
you had to guess is a finding about the card - report it rather than matching the expectation.

## Out of scope

No product edits, no fixes, no changes to the policy itself. The table and its run only.
