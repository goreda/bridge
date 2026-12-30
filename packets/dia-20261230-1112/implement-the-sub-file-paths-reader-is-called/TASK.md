# implement-the-sub-file-paths-reader-is-called - the overload exists and nobody fills it

Block dia-20261230-1112, cut by the croupier on 2026-12-30 at 11:12 +03; card
`implement-the-sub-file-paths-reader-is-called`. Module: gorav. Size S2. integrator: desk
target file: not yet known - finding it is the first job
target tree: the application tree, `archive/gor/Sources/gor`
toolchain: none for the search; a Swift toolchain for anything that compiles
result line: `SUB_FILE_PATHS_OK found=<n> call_sites=<n> reader=<yes|no>`
runnable: yes - the search runs over a tree in this clone; nothing is compiled and nothing is dispatched

**The one sentence this card exists for.** The overload that takes a structured sub-file-paths list was delivered and
nothing passes it a value, so the product behaviour is unchanged and the parameter is decoration.

## Measured at the cut, and what those measurements did NOT cover

Two independent measurements agree that nothing in the pinned packet fills the parameter: the lab reports no call site in
the packet that knows the mpv.conf path, and a static pass over the archive's Sources found sixteen matches for
`mpv.conf` and every one of them a comment; `--config`, `--config-dir`, `--script-opts`, `mpv_initialize` and
`mpv_set_option_string` matched nowhere. The list itself sits in the configuration at
`Resources/vendor/mpv/mpv.conf:76` with twelve entries.

Both of those scans covered the packet archive only. **The application tree was not scanned** - it was scanned at this cut and the numbers are in the packet: 589 files, seven naming mpv.conf, every match a comment, zero call-site lines. The working tree is complete at any depth; the history was taken to 3,102 commits so that a claim about when a reader existed can be made at all. That is the gap this card
closes, and the gap is the reason the card is not a defect report: the call site may exist there, and if it does, the
overload already has its value and the work is a test rather than a writer.

## What the card asks for

1. Answer three questions by file and line, over `archive/gor/Sources/gor` at the base this card pins:
   (a) is there anything that reads `mpv.conf`; (b) is there anything that starts mpv or passes it a configuration
   (`--config`, `--config-dir`, `--script-opts`, `mpv_initialize`, `mpv_set_option_string`); (c) is there a constant that
   carries a configuration path. Each answer is `blob=<sha> line=<n>` or the word `none`, and a `none` names the search
   that produced it and the number of files it read.
2. If a call site exists, connect the overload to it and show the product behaviour changing: the list reaches mpv, and
   the run prints the value it passed. If no call site exists, write the reader and say in the record that the reader
   had to be written, because "the parameter is there and nobody fills it" does not close by itself.
3. Every assertion in the card and in the return carries its base: `blob=<sha> line=<n>` for a claim about a file, and
   for a green line `n=<count>` beside the arm that did not run. A card whose claim cannot be false is not a card - one
   of the nine claims in the runner-stall card was arithmetically unable to fail, and one patch of the audio-track card
   could not compile, and neither was visible to the card's own checks.

## Acceptance

`bash run.sh` prints `SUB_FILE_PATHS_OK found=<n> call_sites=<n> reader=<yes|no>` where `found` is the number of files
read and `call_sites` the number of places that pass a configuration to mpv, and the run fails if any answer in the
record lacks its `blob=<sha> line=<n>`. A green line names the arm that did not run. The run at the cut prints the state
above, and that measurement is what this card was cut on.
