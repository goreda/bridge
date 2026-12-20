# gor-vendor-verify-pack-gate

Project: gor. Kind: guard.

One claim: `tools/vendor-provision.py --verify-pack <payload>` restores every row whose payload bytes hash
to the manifest value, refuses the rows that do not, and ends its output with exactly one gate line
`gate ok=<n> missing=<n> mismatch=<n> unverifiable=<n> required_fail=<n>` whose four status counters add
up to the manifest's row count; on a payload whose bytes match it prints `ok=2 missing=1 mismatch=0
unverifiable=0 required_fail=0` for the three-row fixture, and on a payload with one changed byte it prints
`ok=1 missing=2 ... required_fail=1` and still exits 0 - the verdict is the line, not the exit code.

Executable acceptance is run by: the desk, on snapshots/ec7aa855e-vendor-provision over
snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5, with python3; the desk does not run it.

## The seam

`archive/gor/tools/vendor-provision.py:393` is the entry point that unpacks a payload into a tree, and
`archive/gor/tools/vendor-provision.py:399` is the gate line it prints: five counters in one line, the last
line of the run.

## Why it can be wrong today

The gate line is what a second machine reads to decide whether a payload is the tree, and the tool exits 0
either way - so a run that stops printing a counter, or prints the line before its restore chatter, changes
the verdict without changing an exit code anyone watches. The counters are also the only statement of how
many rows the payload could and could not prove; a counter that stops being incremented silently shrinks
the denominator.

## Scope, stated

The vendor tree is not in the capture, so the acceptance stages the three-row manifest and two-file vendor
tree this packet carries, packs it with the tool from the capture, wipes the staged vendor directory, and
verifies the payload back into it. It proves the gate line and the counters, not the product's real vendor
tree; the same run.sh takes a real gor root as `$1` when one is staged.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `VERIFY_PACK OK rows=3 ok=2 missing=1 mismatch=0 unverifiable=0 required_fail=0 exit=0`, exit 0.
- Red: one byte appended to the payload's `mpv/bin/mpv` in a copy that is green first -> `VERIFY_PACK FAIL changed_byte ok=1 missing=2 required_fail=1 exit=0`, exit 1.
- The count base is manifest rows: 3 rows, of which one is `sha256=unhashed` and therefore can never be
  restored; `ok=2 missing=1` is that split, and the four counters sum to 3 in both arms.
- The red arm starts from a green copy: the payload is packed from the green stage, so the copy it moves one
  byte in is that same payload copied whole.
- `run.sh` prints `ALL_CHECKS_PASS n=4`, printing each case's captured lines and observed exit status, and
  proves the copy green before it tampers.
