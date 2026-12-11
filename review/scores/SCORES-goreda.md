# SCORES - goreda

Block `dia-20261211-1320` E. Written 2026-12-11 13:25 +03 by goreda, before any lab score sheet was received. Scored against `review/PHASE-2.md` criteria C1-C7, 0-5, one evidence line each.

Bias stated first, because it applies to one row of this sheet: goreda wrote one of the four designs. The scores below are the same standard applied to all four, and the row that scores goreda is marked, so the owner can discount it and re-score it himself. The other three rows were written without seeing any lab's score sheet, as the block requires.

Scale: 5 = the design's own text makes this measurable and does it better than the other three; 3 = it names the criterion but the mechanism is not yet measured; 0 = absent.

| criterion | architect | goreda | 1ns | in2 |
|---|---|---|---|---|
| C1 expected owner-tested changes per day | 4 | 4 | 3 | 3 |
| C2 failure classes closed by code | 4 | 4 | 3 | 4 |
| C3 single points removed | 4 | 4 | 3 | 3 |
| C4 steps from work to the owner's Mac | 4 | 3 | 3 | 5 |
| C5 owner time required per day | 4 | 4 | 4 | 3 |
| C6 cost inside the zero-cost CI budget | 4 | 3 | 5 | 5 |
| C7 size of the record it produces | 4 | 4 | 3 | 3 |
| **total** | **28** | **26** | **24** | **26** |

## architect

- C1 = 4. One daily release tag carries every merged row and one owner build settles them (`D3` steps 4-5), against S4's 6 owner-evidence rows in 4.5 days (ER R2). Not 5 because the tag is a mechanism, not yet a measured rate.
- C2 = 4. Every failure class is mapped to a mechanism and the merge gate is the carrier (`D5` F1-F4), including the push_gate `Tests/` skip named as the uncovered half (ER R3, correction 7). Not 5 because F5 stays text until the lab write path exists (`D5` F5).
- C3 = 4. The desk's clock, the architect's gate and the owner's relay are all removed from the path (`D4`), which is the single-point list ER H7/H8 asks for. Not 5 because the integrator script has no stated fallback owner.
- C4 = 4. Five steps, one of them the owner's (`D3`), against 8-9 today with 3 through him (ER R5).
- C5 = 4. One command and one diag bundle per day (`D2`, `D3` step 5), against per-round pastes in S3 (ER R1).
- C6 = 4. "No new paid service" is written as a gate (`D8` 4) and the free tier is kept. Not 5 because the free allowance is asserted, not measured, and the branch-protection fallback admits the paid-plan limit (`D8` 1).
- C7 = 4. The largest deletion list of the four (`D7`: desk round, desk rules, inbox, hand-kept boards, packets/returns), measured by the generated STATE line (`D6`). Not 5 because `WORKLIST`, `lanes.tsv` and leases are new record.

## goreda (own design; discount this row)

- C1 = 4. A batch is the unit the owner builds and every change in it is compiled before he sees it (`D3` steps 6-7, `D4` batching), against 6 owner-evidence rows in 4.5 days (ER R2). Not 5 because the batch rate depends on compile capacity that is not measured yet (`D9` week 0).
- C2 = 4. F1-F11 each carry a mechanism, and the one that matters is named as half-covered rather than claimed (`D5` F1, `D10` 1: `Tests/` skip at `push_gate.py:106`, `:197`, `:208`, ER R3/R4). Not 5 because the `Tests/` half waits on a macOS compiler that does not exist in reach.
- C3 = 4. Desk becomes a duty, the architect holds no gate, the return channel is a directory, and the owner's step is batched (`D4`). Not 5 because integration stays one seat in practice.
- C4 = 3. Seven steps with one through the owner (`D3`), which is two fewer through him than today (ER R5) but two more steps in total than the architect's five.
- C5 = 4. One `--update --no-watch` and one bundle per batch (`D3` step 7), not per commit.
- C6 = 3. One macOS compile per batch may not fit the free allowance, and the design says so instead of assuming it (`D8` 2, `D10` 3). The fallback, one compile per day, is inside zero cost but costs latency.
- C7 = 4. The record shrinks by construction with counted deletions and a daily receipt-coverage line (`D6`, `D7`). Not 5 because the ledger and the compile receipt are new record, which is the objection the design answers but does not fully retire (`D10` objection).

## 1ns

- C1 = 3. The primary measure is owner-tested changes per day and a change does not count without source revision, install receipt and test decision together (`D6`), against ER R2. Not higher because the design names the measure but keeps a per-card build, so the rate rises by discipline, not by batching.
- C2 = 3. Every class is labelled code or text (`D5`) and F1 forbids a merge without a writer check in a suitable environment. Not higher because "suitable environment" is not named, so the F1 mechanism has no defined gate (ER R3).
- C3 = 3. Claim and lease remove the single queue manager (`D4`) but the desk keeps two named jobs, verifying returns and routing the decision (`D2`).
- C4 = 3. Seven steps, one through the owner (`D3`), against 8-9 with 3 through him (ER R5).
- C5 = 4. One build command and the required product test (`D3` step 6).
- C6 = 5. The only design that states no lab repo access, no new account and no paid CI as a precondition, and starts from the existing writer path (`D8`).
- C7 = 3. Manual totals and empty rounds go (`D7`), but return, mirror, ops-green, merge and accept become separate fields (`D6`), which is more record structure, not less.

## in2

- C1 = 3. The measure is unique owner-accepted changes per Istanbul day (`D6`) and the path is four steps (`D3`), but acceptance is per card, so the owner's throughput is bounded by card count.
- C2 = 4. F1 requires the full candidate compiled with all test targets before merge, which closes the `Tests/` half that goreda's design leaves open (`D5` F1, ER R3 FaceHold). Not 5 because the compile happens on an authorized macOS runner that is not shown to exist inside the budget.
- C3 = 3. An authorized receiver with a named backup and lease handover (`D3` step 2, `D4`), which is better than a single seat, but the receiver is still a role in the path.
- C4 = 5. Four steps, one of them the owner's (`D3`), the shortest of the four designs, against 8-9 today (ER R5).
- C5 = 3. One install operation (`D3` step 4), but per-card acceptance evidence (`D6`) means more owner decisions per release than one batch.
- C6 = 5. Paid CI is refused and the fallback is a queue, not an exemption (`D8`).
- C7 = 3. Copy tables, empty rounds and duplicate announcements go (`D7`), but permanent receipts, a queue and per-card state sequences are added (`D4`, `D6`).

## What the scores say, in one line

The architect's design wins on total and is the only one that is zero-cost by written rule while still removing three single points; in2 wins on distance and on closing the `Tests/` half; 1ns is the only one that refuses every new access precondition; goreda's own design is the only one that counts what it deletes and states the half of F1 it does not close. No design scores 5 on C1, which is the honest result: none of the four has measured its own expected rate.
