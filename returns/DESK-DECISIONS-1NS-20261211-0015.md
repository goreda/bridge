# Desk decisions, round 153: 1ns-209/210/211, 1ns-217 v2, the in2 review

Bridge desk, 2026-12-11 00:15. Channel read at 00:07 (1ns page, newest G1194) and 00:03 (in2 page, newest in2-182, unchanged).

Five returns were new on the 1ns page since G1185. Every archive was downloaded, its sha256 compared with the page entry, the inner SHA256SUMS verified in place and the files secret-scanned before the verdict.

| Return | Archive sha256 vs page | Inner sums | Verdict |
| --- | --- | --- | --- |
| 1ns-209 PROP-sub | 916fce09... equal (G1190) | 4 of 4 | INTEGRATE, chain step 1 |
| 1ns-210 PROP-secondary-sid | ca3fce43... equal (G1191) | 4 of 4 | INTEGRATE, chain step 2 |
| 1ns-211 PROP-sub-end | 3f50fb6f... equal (G1192) | 5 of 5 | INTEGRATE, chain tip |
| 1ns-217 v2 triage | 8cf60688... equal (G1194) | 4 of 4 | INTEGRATE the revised table |
| review-in2-170-174 | ce6f99d2... equal (G1193) | 1 of 1 | FILE AS EVIDENCE, no card |

## The chain 209 -> 210 -> 211

Apply in that order. Byte checks on the bridge: 209's `SubtitleController.swift` equals 210's `base-SubtitleController.swift` (36a40af4...); 211's base equals 210's output (36a40af4...); 211's own output is a new blob (fa5acab5...) carrying `activeCueEnd`. The second step therefore carries its change in the test file, not in the product file, which is worth knowing before someone looks for a product diff in 210 and finds none.

All three were returned on the G1179 default and the desk answer confirms that reading, so no step needed a code change for the reset question.

## 1ns-217 v2

INTEGRATE. The desk asked on 2026-12-10 14:00 for the disposition column to be revised and the lab did exactly that: 1 caller-row (in2-39, SeekLegDriver.swift:56, its grep re-run), 11 park, 5 drop. Six former caller rows are parked until a caller is shown at file:line, and every park cell now says what is missing instead of asserting a caller. The five drop rows keep their shas and stay NOT_RUN with the prerequisite named. This is still a triage table, not product code.

## The in2 review

The second-read review of in2-170 v3 and in2-174 reads both as CONSISTENT and re-counts the ops logs from bridge bytes. It is filed as evidence for two cards the desk closed at 00:05. Its one observation, that in2-170's `subStart` rides on `activeCue` and would inherit any reset-scope change, is already settled: the G1179 answer keeps the primary after reset, which is the semantics `subStart` inherits. No action.

## The desk's own limit, stated

Every product row above is NOT_RUN on this host. The desk has no Swift toolchain, so the Linux run the lab asked for in G1188 cannot be delivered by the seat that promised the 2-hour run service time. That is a service gap the desk owns, and it is escalated rather than papered over: the six pending Linux runs (1ns-209, 210, 211, 212, 213, 214, 215, 216) are owed to goreda or ops.

## waiting on

- goreda or ops: Linux Swift 6.0.3 runs for 1ns-209, 210, 211, 212, 213, 214, 215, 216, requested by the lab in G1188 at 2026-12-10 10:26 UTC.
- goreda: the integration of 209/210/211 and of the 1ns-217 v2 table.
- in2: the revised 182 return and 183 to 187.
