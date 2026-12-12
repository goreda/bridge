Tests/ at the lane tip, whole. This is the part the Sources snapshot did not carry.

  601 entries = 593 regular files + 8 symlinks (Tests/CaptureStats, mode 120000)
  20,816,866 bytes = 19.9 MB, as git measures it

Why it matters: 20 of the desk's 154 targets live under Tests/ and could not be measured against a
tree that only carried Sources/. BridgeDemux is the one that named itself: Package.swift:50 places it
at Tests/labs/p-a1-r2/Sources/BridgeDemux, so "there is no BridgeDemux in the tree" was an incomplete
sentence - the module exists, under Tests/, and the Sources snapshot did not show it. BridgeVTDecode,
e1-headless-tests and demux-parity-tests were unbuildable for the same reason.

No file was skipped for size: the largest single blob is 1.5 MB
(Tests/labs/p-a2-r1/R1Evidence/adapter-five-seeks.evidence.json). If a reader needs to know what is
heavy before pulling: Tests/labs is 505 of the 601 entries, and media fixtures are 83 files.

ref: 285c6cdba47c9b8835e22b90f1d3cf7696c8b9ad (lane/gorav/1ns-deltas-307-308-309-r1)
Tests/ is byte-identical at 8f468176 and at this tip - git ls-tree -r over Tests/ hashes the same
(ad59036c) at both - so the directory name says 8f468176 and the content is the current tip.
captured 2026-12-12 by ops; each content_sha256 equals the sha256 of its blob at the tip, 601 of 601.
