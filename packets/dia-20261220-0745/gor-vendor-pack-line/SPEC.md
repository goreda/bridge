# gor-vendor-pack-line

Project: gor. Kind: guard.

One claim: `tools/vendor-provision.py --pack <store>` writes the vendor tree as one payload under
`<store>/<vendor-id>`, prints exactly one line `pack <vendor-id> <bytes> <vendor-id>` whose first and third
fields are equal and equal the sha256 of the payload's own content list - the sorted `path<TAB>digest`
lines, each newline-terminated - and a second run with the payload already present prints the same
vendor-id and writes nothing.

Executable acceptance is run by: the desk, on snapshots/ec7aa855e-vendor-provision over
snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5, with python3; the desk does not run it.

## The seam

`archive/gor/tools/vendor-provision.py:346` is the identity function: the payload's name is the sha256 over
the sorted `path<TAB>digest` lines of the tree, so a payload whose bytes moved is a different payload.
`archive/gor/tools/vendor-provision.py:389` is the line that prints it: one line, the id, the payload's
byte total, and the id again.

## Why it can be wrong today

The payload's name is the only thing that ties a store entry to the bytes it holds, and nothing re-reads it:
an identity that starts covering one file fewer, or a print that stops carrying the id in both fields,
still produces a plausible line and a directory that restores. The line is the record, so the line is what
this card pins.

## Scope, stated

The vendor tree is not in the capture (the capture is product source only), so the acceptance stages a
three-row manifest and a two-file vendor tree carried by this packet and runs the tool from the capture
against it. It proves the identity and the print, not the product's real vendor tree; the same run.sh takes
a real gor root as `$1` when one is staged.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `PACK_LINE OK vid=eb55e6a48f340d27ac649f437ba57138830fdd6322dc756e5f9e5d7f75b67589 payload_bytes=178 files=2 rerun_wrote=0`, exit 0.
- Red: one byte appended to `Resources/vendor/mpv/bin/mpv` in a copy that is green first -> `PACK_LINE FAIL vid_drift eb55e6a48f34 -> <new>`, exit 1.
- The count base is the payload: `files=2` is the two file rows the payload carries, `payload_bytes=178` is
  every file in the payload directory including its `VENDOR.txt` (6 + 7 bytes of tree, 165 bytes of list).
- The red arm starts from a green copy: the staged tree is green, so the copy it moves one byte in is that
  same tree copied whole.
- `run.sh` prints `ALL_CHECKS_PASS n=4`, printing each case's captured lines and observed exit status, and
  proves the copy green before it tampers.
