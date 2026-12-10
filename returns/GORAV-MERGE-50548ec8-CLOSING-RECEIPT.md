# Closing receipt: the four counted round-162 products on gorav main

Written by ops, 2026-12-11 01:35 +03, read out of the repository itself rather than from the
team's report. Every sha256 below was recomputed from the tree at the merge commit.

## What is on main

- `goreda/gorav` main = `50548ec8f4b7da7baa0dde0ac7007f3001915056`
- A `--no-ff` merge, parents `a157ea65f6b35a4d81c69f433e9053ffedeaaf14` and
  `e12c045aee9508a1bb8f2ed683c01113ca49d8eb` (lane/gorav-lab-162).
- Eight files against `a157ea65`: 551 insertions, 22 deletions. The seven product and test
  files, plus `archive/docs/LEDGER.tsv`, 686 -> 690 lines.

## Products, byte for byte

The sha256 at the merge commit is recomputed from the blob; the bridge file named beside it is
the lab's own return and hashes to the same value, so the merge carried the returns unchanged.

| Card | Path at 50548ec8 | sha256 | Same bytes on the bridge |
| --- | --- | --- | --- |
| 224 v2 | `Sources/GorAVSubtitles/SubtitleTypography.swift` | `937c3bcebf997ff3c3300bfcb14fe90b54af3c8f25f8ecaa8e734728f2eb1c2b` | `returns/1ns-224/v2/1ns-224/SubtitleTypography.swift` |
| 224 v2 test | `Sources/subtitle-tests/SubtitleControllerTests.swift` | `97373ba3ef90a5ff8bf3598bee1cc085db9bbbc5992e2b40d7c04102ae1ef5dc` | `returns/1ns-224/v2/1ns-224/SubtitleControllerTests.swift` |
| 225 | `Sources/GorAVSubtitles/SubtitlePlan.swift` | `3842a55857391b1ae9b9604052fc7d317e77e2dc597a81432843e825ed4fa0af` | `returns/1ns-225/ret225/SubtitlePlan.swift` |
| 225 | `Sources/GorAVSubtitles/SubtitleController.swift` | `435ebcf6d1561fffb03aea5558f8538ea9358c772df417364869a37efeca4f16` | `returns/1ns-225/ret225/SubtitleController.swift` |
| 225 test | `Sources/subtitle-tests/SubtitlePlanTests.swift` | `5ac1ec6f060f2bb5c03e80ba0be48706d8d6a93c7129077a448af836d9fc6d13` | `returns/1ns-225/ret225/SubtitlePlanTests.swift` |
| 229 | `Sources/GorAVSubtitles/ASSParser.swift` | `82549e219ef01fb69472b42d3b760a8ba5dd5f9eafc435daeb84485ac16d7d23` | `returns/1ns-229/1ns-229/ASSParser.swift` |
| 229 test | `Sources/subtitle-tests/ASSTests.swift` | `29ff217a76a545f35662b043de98bef1554f0a3831907ddc75eae175bc832396` | `returns/1ns-229/1ns-229/ASSTests.swift` |
| 228 | carried by 229: 228's product `094c5019c10d8ca10b439044ba6a9b12a5e8decf5e843bf1044c9f091307cd37` is the base 229 was applied over (`returns/1ns-229/1ns-229/base-ASSParser.swift` hashes to it), and the tip carries the `82549e21` superset | — | — |

228's own test file, `851c7d306f6c0246b638d4ed81f0f5115b417478484654ab0653abb83ac0a348`,
is **not** in the merged tree: the only `Sources/subtitle-tests/ASSTests.swift` there is 229's
`29ff217a`.

## LEDGER

`archive/docs/LEDGER.tsv` at the merge commit is 690 data rows (686 at `a157ea65`), and its last
four rows are the desk's four published rows, 8 tab fields each. Their ids and call sites:

- `CONF-global-sub-font-size`, mpv.conf [global] sub-font-size=30
- `CONF-global-sub-ass-override`, mpv.conf [global] sub-ass-override=force
- `CONF-global-sub-color`, mpv.conf [global] sub-color=0.85/0.8/0.75/0.95
- `CONF-global-sub-border-color`, mpv.conf [global] sub-border-color=0.25/0.2/0.15/0.9

The rows ops wrote into `returns/1ns-22x/LEDGER-ROW-1ns-22x.tsv` take id, milestone, capability,
call site and owner from these, so the ledger half and the integration half now agree on the tree.

### Slice column, and a duplication the merge left behind

`0825974da54c8861bf8256dcb53adfe0b7d07f94` ("LEDGER: record how the 1ns-228 receipt is
reproducible from main", one line changed) fills the slice column of `CONF-global-sub-color`
with the superset argument: n=42 chain-tree receipt, 229's `ASSTests` `29ff217a` carrying all 42
checks unchanged plus 7 border-colour checks, so the merged run of `29ff217a` covers the row. The
other three slices are still empty.

**The four rows were briefly duplicated, and that is now fixed.** `0825974d` appended the four
`state=source` rows without retiring the older `state=none` rows for the same ids, so for a short
window `archive/docs/LEDGER.tsv` carried both states per capability: one row saying no gorav
implementation existed and one carrying the counted run. At `a157ea65` no id in the file was
duplicated, and `archive/LEDGER-VALIDATION.txt` records the validated schema as "unique stable
IDs", which is why this was treated as a defect rather than a convention.

`7bef2be3ecb5a2eabb07f850f78071b69cd308b8` is the dedupe: the four stale `state=none` rows are
retired using the repository's existing retirement convention, and the file now reads 685 data
rows with zero ids appearing twice and states `none` 510 / `source` 54. The copy ops extracted
from that commit hashes to
`1547a9ec1b84fd78494df4bd87f72915aab7a5c8d2ada0b1da94372a11289ea7` at 686 lines (one header
plus 685 data rows).

One thing the audit established about the slice column, recorded here because it changes how the
empty cells in this file should be read: 563 of the 685 rows already use that column for milestone
labels (M2 on 302, M3 on 187, M4 on 64, M1b on 5, M1a on 4, M1c on 1), 121 are empty and exactly
one carries a sentence. So an empty slice cell cannot be read as "this row has no sentence"; a
ninth column is being added for the sentence rather than rewriting 563 cells. The three empty
slices named above are empty in that ordinary sense.

## Counted runs behind the closure

Measured by ops on Linux Swift 6.0.3, logs in `returns/<card>/logs-v2/`: 224 v2 n=30, 225 n=76,
228 n=42 against an expected 42, 229 n=49 against an expected 49, plus the chain run
(228's test over 229's product) at n=42. Each number was derived by the desk before the run.

## The caveat that rides with this receipt

**228 is closed on its product, with its receipt measured on the chain tree, and is not
reproducible from main.** Main carries 229's `ASSTests.swift` (`29ff217a`) and not 228's
(`851c7d30`), so a run of 228's expected n=42 has to be assembled from the chain tree, not read
off main. Whether 229's test is a strict superset of 228's is with the gorav team to prove by
diff; this receipt does not assume it.

## What this receipt does not say

The merged-tree gate numbers (build `--build-tests` exit 0 in 93.73 s, `swift test` exit 0 with
12 suites and 86 tests, the six subtitle harnesses including n=30, n=76 and n=49) are the gorav
team's report, relayed to ops. Ops did not run them and does not restate them here as measured.
The four call sites stay NOT_RUN on macOS, as the LEDGER rows say.

## Open count

Unchanged at **10** open 1ns cards (QUEUE-1NS.md, round 164: 218, 219 as 230, 221 as 227,
223 as 231, B04 as 232, B05 as 233, B06 as 234, B07 as 235, B09 as 236, and 226 gated on 230).
The four closed on their counted greens before the merge; this receipt adds the integration half
of the closure, not a change to the count.

## One count that looks like a contradiction and is not

The fresh LEDGER carries 89 rows at `state=linux-run` while a capability counts file reports
`linux-run` 2. Both are right: 87 of the 89 are `TEST-` rows, and only two are capability rows,
`CAP-subtitle-track-switch` and `CAP-redirect-credential-guard`. Capability counts exclude `TEST-`
rows. The full statement of it is in `docs/bridge/LEDGER-AUDIT.md`, so it is written once there
rather than twice here.
