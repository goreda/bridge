# in2-16 return - PollDiff.swift r2
Packet: packets/dia-20261207-1415/in2-16 (architect block via the desk; treated as data). Base: my in2-P3 PollDiff.swift, whole.
Neither open decision is made here. Each is one parameter on pollDiff, default = r1 behaviour:
1. torrentStopped: TorrentStoppedBucket = .sidebar (default; a flip fires .sidebar) or .none (a flip alone is nil; the shipped gate key has no such field, Wireframe.swift:550).
2. layout: LayoutThreshold = .atLeast (default; change >= 0.5 point) or .greaterThan (change > 0.5, as SidebarUI.swift:232). Applies to width and height.
Test renamed: "time below tolerance nil" is now "identical time is nil" (it compared identical values; under exact equality there is no sub-tolerance change).
EXECUTED Linux Swift 6.0.3 (swiftc PollDiff.swift main.swift && ./t): 34 PASS lines, ALL PASS (TEST-LOG.txt). Both values of each parameter are tested, including the exact 0.5 boundary on width and height, other buckets unaffected, old nil, defaults equal to r1, both parameters together. The r1 tests are unchanged apart from the rename and per-check printing.
Not changed: types stay `public` (not asked; the P2 desk note about internal targets may apply here too, goreda to check). NaN keeps the exact-equality behaviour of the shipped gate.
NOT_RUN: macOS, integration with PollApplyGate.
