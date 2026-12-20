# gor-vendor-pack-line

Project: gor. Kind: guard.

One claim: `tools/vendor-provision.py --pack <store>` writes the vendor tree as one payload under
`<store>/<vendor-id>`, prints exactly one line `pack <vendor-id> <bytes> <vendor-id>` whose first and third
fields are equal and equal the sha256 of the payload's own content list - the sorted `path<TAB>digest`
lines, each newline-terminated - and a second run with the payload already present prints the same
vendor-id and writes nothing.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The seam

`archive/gor/tools/vendor-provision.py:346` is the identity function: the payload's name is the sha256 over
the sorted `path<TAB>digest` lines of the tree, so a payload whose bytes moved is a different payload.
`archive/gor/tools/vendor-provision.py:389` is the line that prints it: one line, the id, a byte count, and
the id again.

## Why it can be wrong today

The payload's name is the only thing that ties a store entry to the bytes it holds, and nothing re-reads it:
an identity that starts covering one file fewer, or a print that stops carrying the id in both fields,
still produces a plausible line and a directory that restores. The line is the record, so the line is what
this card pins.

## Scope, stated

The vendor tree is not in the capture (the capture is product source only), so the acceptance stages a
three-row manifest and a two-file vendor tree carried by this packet and runs the tool from the tree given
on the command line against it. It proves the identity and the print, not the product's real vendor tree.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `CHECKS gor-vendor-pack-line checks=10 pass=10 fail=0` and `RECEIPT gor-vendor-pack-line cases=4 pass=4 fail=0`, exit 0.
- Red: one byte appended to `Resources/vendor/mpv/bin/mpv` in a copy that is green first -> `CHECK vid_is_content_list FAIL green=eb55e6a48f34 now=<new>`, `CHECKS gor-vendor-pack-line checks=4 pass=3 fail=1`, `RECEIPT gor-vendor-pack-line cases=4 pass=3 fail=1`, exit 1.
- The count base is the payload: the receipt's green checks are ten named checks - source present, line
  shape, id equals the tail field, id equals the content list, payload written, VENDOR.txt matches the tree,
  byte field equals the payload total, the rerun prints the same id, the rerun refuses, the rerun writes
  nothing.
- The red arm starts from a green copy: the staged tree is green, so the copy it moves one byte in is that
  same tree copied whole.
- `run.sh <tree>` prints one `CASE <n> name=<name> result=<PASS|FAIL>` line per case, every checker line
  above it, and the closing `RECEIPT` line; it exits 2 with a usage line when the tree argument is missing.
