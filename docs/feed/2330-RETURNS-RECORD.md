# Desk record: the two 2330 returns, final shape

Both returns arrived 2026-12-20 23:23:45 (1ns, peer message), bytes reached the desk at 23:25. Neither landed as
returned. This file carries the rows to append and the cells to replace; the desk does not edit the bridge.

Verified desk-side from the returned bytes before recording: the HLS archive sha256 `42d31682…` and the fence patch
sha256 `0c330fa5…` match the claims; each patch applies cleanly to the pinned base `4b651d8d8ff6ae24b576a7ca4522f1fafb867bce`
and touches exactly two files, the named source plus the test file.

## RETURNS-1NS.md - two rows to append

| card | lab | date | verdict | lab pin | card commit today | push | reply | state |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `implement-hls-state-recovery` | 1ns | 2026-12-20 | "patched 4/4 passed, exit 0; the exact old source with the same tests exited 1; the separate T4-only control failed at the intended failed-versus-playing assertion" | `4b651d8d8ff6ae24b576a7ca4522f1fafb867bce` | `f8d4e347b7abb43217720d0068fc400ceca4c1ed` | `-` | `-` | accepted with modification - the returned arm revived from `ended` as well as `failed`; the product side ruled from the code that `ended` is recomputed from the media on every update and is not sticky, so only the failed arm stays. The returned T1 and every failed-path assertion are kept. The returned T2 `ended` assertions were removed by us, with the reason written in the commit and in the LEDGER line. Narrowing, not widening. On a lane branch, not merged, held until the owner's build is green |
| `implement-recoverable-fence-refusal` | 1ns | 2026-12-20 | "3/3 typed refusal and success-contract tests passed with a harness-only atomic stand-in, not the production allocator; T4 is intentionally NOT_RUN; the full supplied unit could not compile without missing dependent types" | `4b651d8d8ff6ae24b576a7ca4522f1fafb867bce` | `f8d4e347b7abb43217720d0068fc400ceca4c1ed` | `-` | `-` | accepted in substance, returned shape rejected for integration - a throwing `init` cannot land: the only product construction site is a stored-property initialiser, where a throwing initialiser is not writable, so it would have pushed the change through every place that builds the sink. Reshaped on the product side to a non-throwing `init` carrying the refusal as a typed value on the instance, the three test sites left calling it unchanged, plus a test asserting a refused instance is inert. The lab is not at fault: the card asked for a shape the call site cannot take. Partial as returned: T4 was skipped and the whole-file compile was blocked by three absent dependent types (RTEvent, PumpEndReason, AudioStopOutcome - verified absent from the base file, present only as references). On a lane branch, not merged, held until the owner's build is green |

## QUEUE-1NS.md - two state cells to replace

The rows for these two cards still read `not sent - cut 2026-12-20 23:30, third cut, PACKET_MANIFEST_OK rows=8`.
Replace each state cell with:

- `implement-hls-state-recovery`:
  `sent 2026-12-20 23:20:54 to 1ns, manifest b0650cd9d3154656adf176e3a69b433912527575a21bfef1e628b817afad2253; RETURNED 2026-12-20 23:23:45 - patched 4/4 exit 0, baseline exit 1, T4 control red at the intended assertion (lab's own isolated Linux Swift 6.0.3 run, not a product result); accepted with modification - narrowed to the failed arm, the returned ended assertions removed with the reason in the commit and the LEDGER line; on a lane branch, not merged`
- `implement-recoverable-fence-refusal`:
  `sent 2026-12-20 23:20:54 to 1ns, manifest b96cf0ea75745ab4509e0e071774b970d4ea34782af43762436aaa4e4da564fc; RETURNED 2026-12-20 23:23:45 - PARTIAL: T1-T3 3/3 with a harness-only atomic stand-in, T4 NOT_RUN, whole-file compile blocked by three absent dependent types; accepted in substance, returned shape rejected for integration - reshaped to a non-throwing init with a typed refusal value on the instance, the three test sites unchanged plus an inert-refused-instance test; on a lane branch, not merged`

## LEDGER lines - replacements

- `implement-hls-state-recovery`:
  `implement-hls-state-recovery | base 4b651d8d8ff6ae24b576a7ca4522f1fafb867bce (supplied files) | state revival after successful refresh | LabHLSPlaylist.swift:309 only; :325-330 unchanged | patched 4/4; unchanged T4 red at the intended assertion | NARROWED at landing: failed arm only, the returned T2 ended assertions removed because ended is recomputed from the media every update and is not sticky | lane branch, not merged | 2026-12-20`
- `implement-recoverable-fence-refusal`:
  `implement-recoverable-fence-refusal | base 4b651d8d8ff6ae24b576a7ca4522f1fafb867bce (supplied files) | GenerationFence refusal is typed and catchable | TimingLedger.swift baseline :312-319 | returned shape (throwing init) rejected for integration: the only product construction site is a stored-property initialiser | reshaped to a non-throwing init with a typed refusal value on the instance; three test sites unchanged plus an inert-refused-instance test | returned T1-T3 3/3 harness stand-in, T4 NOT_RUN | lane branch, not merged | 2026-12-20`

## One line each for the desk ledger

- 2330 hls: returned PASS at source scope, landed narrowed; the narrowing is the product ruling that `ended` is not sticky.
- 2330 fence: returned PARTIAL, landed reshaped; the card asked for a throwing initialiser the only call site cannot take.
