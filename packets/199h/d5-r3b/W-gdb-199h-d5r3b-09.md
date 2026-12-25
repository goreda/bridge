# W-gdb-199h-d5r3b-09 - Parameterized promotion adapter (r3: sole adapter owner)
state: OPEN / unclaimed
lab: shared stock (1nstinct + in2tinct; earliest claim wins, one holder)

arch-199h D1 (r3b, pinned to native50 872dcc32d). This packet is the SINGLE OWNER of the parameterized finalizer/ref adapter (lane c: one owner to avoid overlapping edits; d5r3b-10 consumes this interface only). Parameterize the native48 finalizer (repo/ledger/carrier paths, source pin, receipt prefixes, candidate ref, baselines) into an explicit-input adapter; keep result/source-map/executable/baseline binding checks; fail closed. The 14 lane-c fixtures (inputs/199h/d5-10/acceptance/) run ONLY against a safe read-only adapter, never as a promotion. The finalizer's embedded native48 authority/verification strings are historical example data, not authority for any new promotion; provenance is an explicit input validated out of band.

Re-pin note: r3b moves the pin 35f553acd -> 872dcc32d; all excerpt bytes are identical to r3 at the recorded ranges (the only shift is +3 lines before the sess_replace excerpt, now carved at 1660-1720).

Required acceptance: All 14 cases through the real adapter: positives exit0, negatives refuse for the intended reason (adapter-results.json inspected); no mutation anywhere.

Outcomes: a production change with executed semantic tests, or 'verified-not-needed with evidence' where this packet says so. The executed starter proof is a clean source-only materialization of exact pinned excerpts, not a full Swift package build. Full excerpts below are read-only input until this packet is claimed. Earliest claim wins across both labs; 2h lease expiry without holder commit. No product ref or billing changes. Return patch and exact logs, or the evidence document. Preserve all existing supported behavior. Native compile queues after Linux verification (through the D1 route); native/UI/runtime NOT_RUN unless actually executed. No licensed bytes, no credentials.

```packet-json
[product source removed 2026-12-25: 85 lines of product code; BLOCK 2536(a)]
```

```python id=inputs/199h/d5-10/native48-finalizer.py:1-48
[product source removed 2026-12-25: 48 lines of product code; BLOCK 2536(a)]
```

```python id=inputs/199h/d5-10/native49-emitter.py:1-31
[product source removed 2026-12-25: 31 lines of product code; BLOCK 2536(a)]
```

```python id=inputs/199h/d5-10/production-integrity-gate.py:1-6
#!/usr/bin/env python3
"""Run the exact fail-closed preinstall integrity branch from production build.sh.
Only this read-only branch is extracted; no fetch, source copy, install or launch.
"""
import pathlib,subprocess,argparse,json
p=argparse.ArgumentParser();p.add_argument('--root',type=pathlib.Path,required=True);a=p.parse_args();r=a.root.resolve();s=(r/'build.sh').read_text();start=s.index('    if ! /usr/bin/python3 "$src_root/tools/architecture.py" --root "$src_root" --integrity-only; then');end=s.index('\n    fi',s.index('manifest_tree_test.py" >/dev/null',start))+len('\n    fi');block=s[start:end];q=subprocess.run(['bash','-c','src_root="$1"\n'+block,'production-integrity-gate',str(r)]);print('PRODUCTION_BUILD_SH_INTEGRITY_BRANCH '+json.dumps({'exit':q.returncode,'root':str(r),'no_install':True}));raise SystemExit(q.returncode)
```

```python id=inputs/199h/d5-10/prepare-native-candidate.py:1-24
[product source removed 2026-12-25: 24 lines of product code; BLOCK 2536(a)]
```

```python id=fixtures1
from pathlib import Path
import hashlib, os, sys
sys.dont_write_bytecode = True
ROOT = Path(os.environ.get("PRODUCT_ROOT", Path(__file__).resolve().parents[3]))
CHECKS = [["inputs/199h/d5-10/native48-finalizer.py", 1, 48, "d94c442950fc09f05bea451a78110a166d4c7d53ef32a47143b73cf24547c350"], ["inputs/199h/d5-10/native49-emitter.py", 1, 31, "6d4c52bcf6c5a84c29fcf7065c168dd8000cb1e89d32a91606df69450a9e0843"], ["inputs/199h/d5-10/production-integrity-gate.py", 1, 6, "cba3f632818e0809fbf252f13b6bf2dbe0d7882be29a9b4d088278d658d35046"], ["inputs/199h/d5-10/prepare-native-candidate.py", 1, 24, "f9507c768983610ffe44df5bf52c5dfa79271633f5a5466c087df772d6dd97bc"]]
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
print("BASELINE_SOURCE_PIN_PASS W-gdb-199h-d5r3b-09; baseline only, product change and semantic test still required")
```

```text id=actual_run_log
BASELINE_SOURCE_PIN_PASS W-gdb-199h-d5r3b-09; baseline only, product change and semantic test still required
```
