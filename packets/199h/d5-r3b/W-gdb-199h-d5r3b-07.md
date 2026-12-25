# W-gdb-199h-d5r3b-07 - Seek per-origin regression (r3: real API surface)
state: OPEN / unclaimed
lab: shared stock (1nstinct + in2tinct; earliest claim wins, one holder)

arch-199h D4a (r3b, pinned to native50 872dcc32d). The composition lands the per-origin fix via seekTargets() + mediaRelativePosition(streamOrigin:) using seekDescriptor(session:), referenceOrigin and audioTimebase (excerpt below). Lane c: use the real API surface - audioStart is not automatically the API origin - and no separate Python audio model; the fixture must model the excerpted Swift semantics directly. 'verified-not-needed with evidence' is an accepted outcome.

Re-pin note: r3b moves the pin 35f553acd -> 872dcc32d; all excerpt bytes are identical to r3 at the recorded ranges (the only shift is +3 lines before the sess_replace excerpt, now carved at 1660-1720).

Required acceptance: Fixture over the real API semantics: nonzero start_origin per stream, filmTime maps to the correct relative target per origin.

Outcomes: a production change with executed semantic tests, or 'verified-not-needed with evidence' where this packet says so. The executed starter proof is a clean source-only materialization of exact pinned excerpts, not a full Swift package build. Full excerpts below are read-only input until this packet is claimed. Earliest claim wins across both labs; 2h lease expiry without holder commit. No product ref or billing changes. Return patch and exact logs, or the evidence document. Preserve all existing supported behavior. Native compile queues after Linux verification (through the D1 route); native/UI/runtime NOT_RUN unless actually executed. No licensed bytes, no credentials.

```packet-json
[product source removed 2026-12-25: 67 lines of product code; BLOCK 2536(a)]
```

```swift id=Packages/gorav/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift:981-1027
[product source removed 2026-12-25: 45 lines of product code; BLOCK 2536(a)]
```

```python id=fixtures1
from pathlib import Path
import hashlib, os, sys
sys.dont_write_bytecode = True
ROOT = Path(os.environ.get("PRODUCT_ROOT", Path(__file__).resolve().parents[3]))
CHECKS = [["Packages/gorav/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift", 981, 1027, "949c04a0a7270df1bf75278d7321507b572ecec9af12cd9bc2f612b09992ba70"]]
bad = []
for rel, a, b, want in CHECKS:
    lines = (ROOT / rel).read_text().splitlines(keepends=True)
    data = "".join(lines[a-1:b]).encode()
    got = hashlib.sha256(data).hexdigest()
    if got != want:
        bad.append((rel, a, b, got))
if bad:
    for rel, a, b, got in bad:
        print("PIN_MISMATCH " + rel + ":" + str(a) + "-" + str(b) + " got=" + got)
    sys.exit(1)
print("BASELINE_SOURCE_PIN_PASS W-gdb-199h-d5r3b-07; baseline only, product change and semantic test still required")
```

```text id=actual_run_log
BASELINE_SOURCE_PIN_PASS W-gdb-199h-d5r3b-07; baseline only, product change and semantic test still required
```
