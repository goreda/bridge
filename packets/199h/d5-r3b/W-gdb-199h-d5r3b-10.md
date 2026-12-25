# W-gdb-199h-d5r3b-10 - Promotion ref-race gate (r3: on the 09 interface)
state: OPEN / unclaimed
lab: shared stock (1nstinct + in2tinct; earliest claim wins, one holder)

arch-199h D1b (r3b, pinned to native50 872dcc32d). Atomic-promotion ref-race enforcement built ON d5r3b-09's adapter interface (single-owner rule: 09 owns the adapter; this packet adds only the expected-old-ref revalidation-at-mutation path). Injected ref reads; recheck immediately before mutation; a single earlier check is insufficient. Read-only on Linux; never run as a promotion.

Re-pin note: r3b moves the pin 35f553acd -> 872dcc32d; all excerpt bytes are identical to r3 at the recorded ranges (the only shift is +3 lines before the sess_replace excerpt, now carved at 1660-1720).

Required acceptance: atomic-promotion-ref-changes-after-precheck and atomic-promotion-stale-ref refuse for the intended reason; positive promotion case exits0.

Outcomes: a production change with executed semantic tests, or 'verified-not-needed with evidence' where this packet says so. The executed starter proof is a clean source-only materialization of exact pinned excerpts, not a full Swift package build. Full excerpts below are read-only input until this packet is claimed. Earliest claim wins across both labs; 2h lease expiry without holder commit. No product ref or billing changes. Return patch and exact logs, or the evidence document. Preserve all existing supported behavior. Native compile queues after Linux verification (through the D1 route); native/UI/runtime NOT_RUN unless actually executed. No licensed bytes, no credentials.

```packet-json
[product source removed 2026-12-25: 73 lines of product code; BLOCK 2536(a)]
```

```python id=inputs/199h/d5-10/native48-finalizer.py:1-48
[product source removed 2026-12-25: 48 lines of product code; BLOCK 2536(a)]
```

```python id=inputs/199h/d5-10/production-integrity-gate.py:1-6
#!/usr/bin/env python3
"""Run the exact fail-closed preinstall integrity branch from production build.sh.
Only this read-only branch is extracted; no fetch, source copy, install or launch.
"""
import pathlib,subprocess,argparse,json
p=argparse.ArgumentParser();p.add_argument('--root',type=pathlib.Path,required=True);a=p.parse_args();r=a.root.resolve();s=(r/'build.sh').read_text();start=s.index('    if ! /usr/bin/python3 "$src_root/tools/architecture.py" --root "$src_root" --integrity-only; then');end=s.index('\n    fi',s.index('manifest_tree_test.py" >/dev/null',start))+len('\n    fi');block=s[start:end];q=subprocess.run(['bash','-c','src_root="$1"\n'+block,'production-integrity-gate',str(r)]);print('PRODUCTION_BUILD_SH_INTEGRITY_BRANCH '+json.dumps({'exit':q.returncode,'root':str(r),'no_install':True}));raise SystemExit(q.returncode)
```

```python id=fixtures1
from pathlib import Path
import hashlib, os, sys
sys.dont_write_bytecode = True
ROOT = Path(os.environ.get("PRODUCT_ROOT", Path(__file__).resolve().parents[3]))
CHECKS = [["inputs/199h/d5-10/native48-finalizer.py", 1, 48, "d94c442950fc09f05bea451a78110a166d4c7d53ef32a47143b73cf24547c350"], ["inputs/199h/d5-10/production-integrity-gate.py", 1, 6, "cba3f632818e0809fbf252f13b6bf2dbe0d7882be29a9b4d088278d658d35046"]]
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
print("BASELINE_SOURCE_PIN_PASS W-gdb-199h-d5r3b-10; baseline only, product change and semantic test still required")
```

```text id=actual_run_log
BASELINE_SOURCE_PIN_PASS W-gdb-199h-d5r3b-10; baseline only, product change and semantic test still required
```
