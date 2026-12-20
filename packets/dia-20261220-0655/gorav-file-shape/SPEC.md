# gorav-file-shape

Project: gorav. Kind: guard.

One claim: All 149 files under Sources end with a newline byte, and none of them contains a CRLF pair.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

A file with no final newline shows a spurious last-line change in every diff that follows, and a CRLF pair inside a Swift file is invisible in review and changes what the compiler sees. Both are properties of bytes, and no reader of a snapshot can see them.

## What is on the bridge today

All 149 files under Sources end with `\n`, and no file carries `\r\n`.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `SHAPE_OK 149/149 newline=149 crlf=0`, exit 0.
- Red: the final newline byte stripped from `Sources/GorAVCore/Boundary.swift` in a copy that is green first -> `NO_TRAILING_NEWLINE Sources/GorAVCore/Boundary.swift`, `SHAPE_FAIL 148/149 newline=148 crlf=0`, exit 1.
- The count base is files: `148/149` counts files with no finding against files scanned, `newline=` counts files whose last byte is `\n`, and `crlf=` counts files containing `\r\n`. A file with both defects is one affected file and two findings.
- The red arm starts from a green copy: the tree as it stands is green, so the copy it moves one thing in is that same tree copied whole.
- `run.sh` prints `ALL_CHECKS_PASS n=4`, printing each case's captured lines and observed exit status, and proves the copy green before it tampers.

## Limits

The scope is two byte properties - a final newline and the absence of a CRLF pair - and nothing here reads encoding, a stray carriage return that is not part of a pair, or what the file says.

## Pin candidate

- `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/GorAVCore/Boundary.swift:272` anchor `}` - the last line of the file the red arm strips the newline from

Pin generation stays with ops; this is the candidate, read off the tree named above.
