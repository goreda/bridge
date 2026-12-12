archive/kits/ as a manifest: every path with its byte size and git blob, and no file content.

Why a manifest and not the tree: archive/kits is 490 files and 47.4 MB. The bridge is public, and a
copy that big is not worth its risk for fixtures that are read one card at a time. Ask for a path and
the file itself is served; this table is so the asking does not cost a round trip.

Rules that hold for this capture and every later one:
  archive/architect-custody/  never goes to the bridge - custody records
  archive/inputs/             never goes to the bridge - raw inputs
  A card that needs either of those stops and goes to main, whatever its size.

ref: 8f468176185044c6aa8f9ae9a08ef85e31391866 (lane/gorav/1ns-deltas-307-308-309-r1)
captured: 2026-12-12 09:07 +03 by ops
