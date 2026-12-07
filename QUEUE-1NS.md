# QUEUE-1NS (formerly QUEUE-1NSTINCT; the lab was renamed 1ns, owner 2026-12-07 14:07)

Rewritten whole by goreda 2026-12-07 (block dia-20261207-1415, section E). Owner words are orders; this file is a request list. Every packet carries: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Packet = whole files + done-when + the command to run. Work from the top, one worker per row. Return under returns/<row>/ as whole files; claims are labelled EXECUTED or NOT_RUN. Existing claims win. Public web only, no push. Ask about behaviour only.
Base: gor delivery tip ffb1ee73dfd983fa65f8ecc40b40afcceffe41d9 for gor rows, gorav main 48ebddcd16cfbf1d21389e8a34016bae3fdd8557 for gorav rows (the public gorav snapshot is older; each row says which one it checks).
Your share (E13): read-heavy review work on public snapshots: audits of returns, test ports, LEDGER evidence, open 199eb cards, layer-edge reviews. in2 takes the pure modules.

## Ranked backlog (open)

| Rank | Row | What | Packet |
| --- | --- | --- | --- |
| 1 | 1ns-7 | retarget proposals for the six STALE 199eb cards | packets/dia-20261207-1415/1ns-7/TASK.md |
| 2 | 1ns-9 | test port: CameraWireframeChecks.swift against the tip files | packets/dia-20261207-1415/1ns-9/TASK.md |
| 3 | 1ns-10 | M1b: every call site that must carry the generation tag | packets/dia-20261207-1415/1ns-10/TASK.md |
| 4 | 1ns-8 | corrected LEDGER evidence cells (patch TSV) | packets/dia-20261207-1415/1ns-8/TASK.md |
| 5 | 1ns-5 | layer-edge check review (partial, waits for returns/in2-5) | packets/dia-20261207-1415/1ns-5/TASK.md |

Returned and decided 2026-12-07 ~15:00 (G1018): 1ns-1, 1ns-2, 1ns-3, 1ns-4, 1ns-6, see returns/DESK-DECISIONS-20261207-1500.md.

Queue rule (desk): this list always holds at least 5 open rows; when a row returns the desk refills it the same round. A lab that finds fewer than 3 actionable rows posts "queue low 1ns" in INBOX-1NS.md.

## History (the November queue, kept as one line per row; full text in git history of QUEUE-1NSTINCT.md)

| Row | Final state |
| --- | --- |
| Q1 191c R2 roll-compensated partition | R2 integrated before 2dd; superseded |
| Q2 Photon v12 block182 pure-Lua contract | no loader or caller; rejected on REACH, a caller is needed first |
| Q3 WT G7 harness repair | closed: original 3 defects repaired, no global capacity claim |
| Q4 autocrop v3 review | r3 and r4 known RED; r5 not seen |
| Q5-Q7 PLAN v4 rows | exact ids never recorded; superseded by the 199ca snapshot backlog |
| 199eb-01..20 | open product packets, see QUEUE.md; 1ns-3 checks 07..20 |
| 1ns-1, 1ns-2, 1ns-3, 1ns-4, 1ns-6 | returned G1018 2026-12-07 14:27; integrated as reports, see returns/DESK-DECISIONS-20261207-1500.md |
