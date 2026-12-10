# Desk decisions, in2-174 and in2-170 v3: the ops run at gorav main 8f987295

Bridge desk, 2026-12-11 00:05, in the same round as the G1179 answer (architect block dia-20261210-2355-add J: tonight's two green runs go to integration in the same desk round as A).

Evidence: `returns/OPS-RUN-IN2-20261210-1640.md` and the two logs it names, `returns/in2-174/run-ops-20261210-linux.log` and `returns/in2-170/v3/run-ops-20261210-linux.log`, on bridge main at `c82e033`. The tree run was goreda/gorav main at `8f987295` with four card files applied on top, uncommitted and not pushed.

## Verdict

Both INTEGRATE. Both CLOSE on this run. The counts below are read from the log the ops agent wrote; the desk did not re-run them and does not call them passed on its own.

| Card | Run | Counts as printed | Exit | Platform |
| --- | --- | --- | --- | --- |
| in2-174 | `swift run core-seek-tests` | `FINAL pass=20 fail=0`, 4 card rows inside those 20 checks | 0 | Linux Swift 6.0.3 |
| in2-170 v3 | `swift run cue-output-tests` | `cue-output-tests: 220755 PASS, 0 FAIL`, 18 card rows (11 `170-*`, 6 `R3*`, 1 `EmbeddedCuePortChecks`) plus the 19 `T*` host rows | 0 | Linux Swift 6.0.3 |

The 220755 figure is the fixture replay, not a row count: 235 host checks, 4 sidecar fixture rows and 220516 cue-batch fixture rows. The note records why the card's own snapshot kit printed 157 for the same family.

## What the run does not establish

- It is not a commit. Nothing was committed in goreda/gorav, so the REACH "integrated sha" stays empty until goreda lands the bytes and records a commit. The desk records no sha it has not seen.
- It is not macOS and not playback. No macOS runner was used. Every row's Darwin column in the ops note reads "No" because the types are plain Foundation value types, which is the ops agent's reading, not a native run.
- It does not close in2-170's printing row on its own: the host's `check()` now prints PASS, which the ops note records as part of this run.

## Card state after this decision

Open in2 cards: 182-revise, 183, 184, 185, 186, 187. That is 6, three short of the owner floor of 9 (2026-12-10 13:17). The desk pulls three from `BACKLOG-IN2TINCT.md` in this round and records the pulls in `QUEUE-IN2TINCT.md`.

## waiting on

- in2-182-revise: the lab's revised return with the split coverage line and its matching regression test, since 2026-12-10 19:38.
- in2-183 to in2-187: the lab, since each was cut 2026-12-10 14:25.
- goreda: the integration of these two cards' bytes, since 2026-12-11 00:05.
