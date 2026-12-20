# Card: the bootstrap path's delivery gate runs as a probe once, then as a verdict

**Opened** 2026-12-14. **Owner of the card:** the ops seat that landed it.

## What is true today

`gor_install_architecture_assets` (build.sh) is the architecture-bootstrap / partial-overlay entry
point. Until this commit it ran only `arch_check.py --integrity-only` and went straight to
`gor_install_tree`: `manifest_tree_test`, the vendor lock and `delivery_gate.py` never ran on that
path. The owner's install on 2026-12-14 went through this path (`source backup: …-pre-architecture-bootstrap
(architecture-bootstrap)`, `partial overlay (architecture-bootstrap): delivered file list left
unchanged`) and its log carries no `delivery gate` line at all - the chain had never run on his Mac.

## What this commit does

The chain now runs on that path too, before the first write, and prints its verdict either way:
`delivery gate PASS (every step ran and passed) before the first write` on success, `delivery gate
PROBE on this host: FAIL …` with the FAIL/NOT_RUN names on failure, and `INCOMPLETE … not run: …`
when steps could not run on the host.

On a FAIL the run **continues** and records a finding (`architecture_bootstrap_gate`), because the
chain is red on CI today (four steps: characterization, session_logs, camera_effects,
architecture_run) and a hard refusal on a verdict no target host has produced would stop the owner's
install for a reason we cannot yet name on his machine.

## What closes it

The next delivery: the probe's own line from the owner's log is the evidence. If it reads PASS, this
card becomes "verdict on, probe removed" and the refusal branch is restored in that same commit. If it
reads FAIL, the four names in that line are the measurement to fix, and the refusal is restored only
once the chain is green on his host.

**No delivery ships while this card is open without the probe line being read and quoted.** That is
the whole point: "it never ran" must not be able to look like "it passed" again.
