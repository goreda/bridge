# returns/in2-5 - gorav layer check (Linux CI upward-edge check)

- layer_check.py: Python 3 stdlib only, Linux. (1) derives the target->layer
  table from "// Layer:" headers and prints it (mixed headers WARN, majority
  wins); (2) FAILs on upward edges in Package.swift target dependencies AND
  on any file whose "// Uses:" names a type declared in a higher layer;
  (3) files with no "// Layer:" header are WARN, not FAIL; (4) prints files
  per layer and offending edges as file:line; exit 1 on any FAIL. Parser
  assumptions are stated in the script header.
- fixture/: a 3-target tree with ONE deliberate upward edge (Bad L1 ->
  Render L3 in Package.swift, plus the matching // Uses: edge).
- fixture-run.log: EXECUTED: exit 1, both the Package.swift edge and the
  file-level Uses edge reported as file:line. PASS.
- packet-parse.log: EXECUTED parse check on the packet's attached
  Package.swift (253 target edges read; no layer table available without
  the tree headers, so no FAIL/WARN adjudication).
- mirror-smoke.log: EXECUTED smoke run on the bridge mirror
  src/gorav@4dbed5f4 (6 swift files): all six carry NO "// Layer:" header
  (WARN x6, exit 0).
BLOCKER (NOT_RUN with named prerequisite): the real run "on the current
gorav main 48ebddc" (301 source files, the real edge list and FAIL/WARN
counts) needs the gorav tree at 48ebddc. goreda/gorav is private (clone
needs credentials, which I do not use); the bridge mirror src/gorav@4dbed5f4
is a partial 8-file mirror at an older commit whose files carry no layer
headers, so the target->layer table cannot be derived from it. Needed: the
gorav main 48ebddc tree (or just Sources/*/ + Tests/*/ file headers plus
Package.swift). The script is ready; the run takes seconds once the tree is
available.
