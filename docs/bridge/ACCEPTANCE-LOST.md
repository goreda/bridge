# Acceptance records that did not survive the 2026-12-26 reclassification

On 2026-12-26 21:08 commit `0f7cd2d78` split `accepted` into `accepted-pending-landing` and `landed`. Twenty-eight
rows that carried `accepted` before the split now carry `unrecorded`. None of them can be restored: every one ended
in a terminal status that is not a landing - withdrawn, retired, superseded, void, absent-at-tip or parked - and none
carries a landing commit. Restoring the word would assert an acceptance for work that was retired, which is worse
than the empty cell. They are listed here by name so they are not mistaken for rows nobody has classified.

Counted 28, restored 0, listed 28.

| card | status it ended in | verdict source on the row |
|---|---|---|
| `1ns-321` | withdrawn | (none) |
| `1ns-322` | retired | (none) |
| `1ns-332` | absent-at-tip | (none) |
| `1ns-harness-17` | retired | RETURNS-1NS.md, card 1ns-harness-17 |
| `cap-the-unsent-store` | withdrawn | peer record 2026-12-23 03:20 (middots seat): unsent-keep.js has no cap or eviction, its... |
| `equal-sum-two-populations` | superseded | RETURNS-1NS.md, card equal-sum-two-populations |
| `gorav-import-closure` | superseded | gorav architect return, returns/HISTORY.md commit [ref], measured against packet slice ... |
| `gorav-import-edges` | retired | RETURNS-1NS.md, card gorav-import-edges |
| `gorav-two-digests` | superseded | gorav architect return, returns/HISTORY.md commit [ref], measured against packet slice ... |
| `implement-a-device-failure-is-not-a-missing-flow` | retired | peer record 17:48:48 (relayed by the i2i agent 17:48; the material is held privately by... |
| `implement-a-feed-refusal-names-which-refusal` | retired | RETURNS-1NS.md, card implement-a-feed-refusal-names-which-refusal, receipt cell |
| `implement-an-outage-is-not-a-missing-flow` | superseded | (none) |
| `implement-fetch-calls-carry-their-deadline` | superseded | RETURNS-IN2TINCT.md, card implement-fetch-calls-carry-their-deadline; superseded by 202... |
| `implement-interval-walk-starts-at-the-window-edge` | superseded | peer record 22:25:26 |
| `implement-read-boundary-reports-its-failure` | parked | (none) |
| `implement-seek-leg-does-not-mute-on-a-teardown-nil` | withdrawn | (none) |
| `implement-subtitle-cue-delivery-names-its-nil` | withdrawn | (none) |
| `implement-unreadable-scope-is-not-nothing-unsent` | parked | (none) |
| `implement-v2-marker-without-its-binding-is-not-a-legacy-marker` | parked | (none) |
| `in2-226` | retired | (none) |
| `in2-227` | retired | (none) |
| `in2-228` | retired | (none) |
| `in2-228-r4` | void | (none) |
| `in2-facade-surface-01` | retired | RETURNS-IN2TINCT.md, card in2-facade-surface-01 |
| `latest-snapshot-stale` | withdrawn | (none) |
| `report-what-cleanup-left` | retired | record |
| `report-whether-the-wireframe-expected-value-or-the-measurement-is-wrong` | superseded | (none) |
| `stem-hyphen-defect` | superseded | (none) |

Statuses, counted: retired 10, superseded 8, withdrawn 5, parked 3, absent-at-tip 1, void 1.
