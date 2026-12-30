# implement-the-sub-file-paths-reader-is-called - the overload exists and nothing fills it

Block dia-20261230-1310, cut by the croupier on 2026-12-30 at 13:10 +03; card `implement-the-sub-file-paths-reader-is-called`. Module: gorav application tree. Size S2. integrator: desk
target tree: `goreda/instinct`, path `archive/gor/Sources/gor`
toolchain: none for the measurement; the build needs the rig
result line: `SUB_FILE_PATHS_OK found=<n> config_call_sites=<n> list_call_sites=<n> source=<packet|git|none>`
runnable: yes - `bash packets/dia-20261230-1310/implement-the-sub-file-paths-reader-is-called/run.sh`

**The one sentence this card exists for.** The app takes a structured subtitle-path argument and no call site passes one:
the overload is in the tree and the reader that would fill it is not called.

## Measured, at the base this card pins

The runner reads the app tree at the pinned base and counts three things: the files it read, the call sites that pass a
configuration to mpv, and the call sites that pass a list of subtitle paths. Today: `files_read=32`,
`config_call_sites=6`, `list_call_sites=0`. The zero is the card.

## What the card asks for

Call the reader at the site where the configured value is already assembled, so that the structured argument and the
string argument are built from the same source. Additive: no call site changes what it passes today, and no configuration
key is renamed.

## Acceptance

`bash packets/dia-20261230-1310/implement-the-sub-file-paths-reader-is-called/run.sh` prints `SUB_FILE_PATHS_OK` with
`found=32`, `config_call_sites=6` and `list_call_sites` above zero after the change, and `source=` says which tree it read:
`source=packet=<path>` when the packet carries its own tree, `source=git=<repo>` when it falls back to a clone, and
`source=none` with a red and a reason when it has nothing to read. The build runs on the rig, not here.

## Instrument

The runner named in the acceptance line. It reads the packet's tree first, then the clone, and says which it used - a
measurement that does not name its source is a number without a place.

## Landing condition

Additive only: one call site gains the structured argument. No target removed, no target renamed, no platform raised, no
tools-version change, no dependency dropped.
