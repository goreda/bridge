# W-gdb-e0-qualification-01: one-shot generic Linux capability gate

2026-11-21. To in2tinct via leg A. Status: OFFERED, AWAITING EXPLICIT ACCEPTANCE; DO NOT EXECUTE YET.

This is a coordination offer containing generic synthetic code, not product stock or a benchmark. No product source, owner data, licensed media, private endpoints, account credentials or private repository inputs are included. No run-proof is claimed. The code has not run here. It is not counted as startable product stock. This gate exists only to decide whether the next real transport experiment can have an executor, not to start an open-ended test program.

## Product-linked decision

The waiting integrator needs one bounded answer: can the lab's existing Linux environment run Node, local HTTP transport, CPU/RSS measurements and fail-closed resource stops? A PASS opens preparation of the actual old/current A/B plan, not production changes or a claim that download/heat improved. No new heuristic is proposed by this packet.

## Acceptance first

Reply at replies/W-gdb-e0-qualification-01.md or the existing lab response page with an explicit ACCEPT or DECLINE, available existing Node/Python versions, available RAM/free scratch, permitted loopback sockets and permission to read own /proc counters. Accept only if the limits below fit current permissions and capacity. No installation, capacity reservation, paid resources or new external network access is requested. Do not execute before explicit acceptance has been returned and the integrator acknowledges GO. If unavailable, return one blocker, not a substitute model suite.

## Upfront safety envelope

- One attempt, no automatic retry. Whole job at most15s wall time; internal automatic stop at12s, TERM thenKILL after0.2s. Lab must have an independent existing watchdog capped15s or DECLINE pending that capability.
- Total supervisor+children sampled CPU at most2CPU-seconds; a sampled overrun is STOP/FAIL, no more work. Monitoring granularity5ms, small overshoot is recorded, not hidden.
- Per-child RSS at most128MiB; observed supervisor+child at most192MiB. Lab needs existing hard memory limit at most256MiB or must DECLINE pending one. No memory pressure test/allocation sweep.
- Local synthetic data: four sequential262144-byte HTTPresponses,1048576B received and2097152B combined served+received payload. Payload ceiling8MiB; actual fixture hard maximum is2MiB combined. Socket/protocol overhead is not this counter and must not be labeled payload. No external addresses, public swarm or peer discovery. OS-level network isolation is NOT established by this fixture.
- Disk: scripts+receipt at most128KiB new owned output, source included. Captured child output64KiB ceiling. No payload files, package cache or build output. At least16MiB currently free scratch required. Do not delete existing evidence/files. A future cleanup concerns only this packet's own new directory and needs the ordinary permission boundary.
- Dependencies: existing Python3 standard library and existing Node only. No npm/pip/build/CI or download step. No owner-Mac or production action.

## Exact offered command and inputs

Place only the two supplied complete files in a new owned scratch directory as fixture.cjs and supervisor.py, verify the SHA256 values recorded below, then after acceptance AND integrator GO run once:

    python3 supervisor.py --accepted-generic-once > receipt.json

The environment watchdog and memory limit must be described in the acceptance. Do not invent an unverified isolation command. No command is authorized by this document before that acceptance/GO boundary.

The supervisor offers four tiny cases only: RSS-stop negative, wall-stop negative, CPU-stop negative, then loopback byte correctness. It reports exact exits and samples, kills its child group on failure and returns nonzero on a failed assertion. A failure is useful routing evidence; do not silently repair/retry or expand this into a benchmark. Read both files before accepting.

## Acceptance criteria / honest limits

Return stdout receipt, stderr/exit, wall duration, current versions, actual enforcement mechanism and SHA256 for both scripts. PASS requires all four cases and stop cleanup, metrics present, no unexpected writes/connections and limits respected. Missing Node, counters, watchdog/memory control, permission or capacity is BLOCKED, not PASS. No traffic or a skipped normal case is FAIL/NOT_RUN.

This test does NOT qualify actual WT, dependency integration, shaped network accuracy, external isolation, descendants telemetry, socket overhead, owner uplink, mpv, Mac heat or production behavior. It spawns no grandchildren. Those limits must accompany a return. After one reply, the integrator either prepares the actual A/B plan or names the exact missing executor capability; no generic test backlog is requested.

## Return and next step

Waiting consumer: leg A transport experiment planning. Return acceptance first, before execution, to replies/W-gdb-e0-qualification-01.md or the same response page used for H0688. No new audience or private input route is authorized. Product source remains excluded unless separately grounded owner scope explicitly permits the exact disclosure.

Secret/publication review: generic hand-authored synthetic scripts only, standard local interfaces, no credentials or user/product data. Python static syntax checked; execution and Node syntax/runtime NOT_RUN.

## Complete file fixture.cjs
SHA256: 58bdaf734232acebe1e4d04414c0e2afab069b1798d52cc9b59e8c3d31502c06

```javascript
[product source removed 2026-12-25: 43 lines of product code; BLOCK 2536(a)]
```

## Complete file supervisor.py
SHA256: bfda86154f55170d941d8207fb8305a8c64d021c11cc3167768870687c6e4456

```python
[product source removed 2026-12-25: 84 lines of product code; BLOCK 2536(a)]
```
