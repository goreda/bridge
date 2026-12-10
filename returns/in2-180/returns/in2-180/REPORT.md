# in2-180 return: sub-ass-override=force - force drops the cue's ASS overrides, the configured style wins
Bridge tip 705a5ad2 (round 125), card read 09:57 UTC from packets/dia-20261210-1245/in2-180/TASK.md. LEDGER row CONF-global-sub-ass-override (mpv.conf [global] sub-ass-override=force).

TREE: vendored gorav package (bridge snapshot e789bae7 archive/gor/Packages/gorav) with the packet's main-tip SubtitlePlan.swift and SubtitlePlanTests.swift swapped in (BASE-SHA256.txt verified OK). The main-tip plan file is AHEAD of the vendored one (the feedMs typed-extension and the in2-80 PlayRes fixes), so the returned product file is exactly main tip + this card's change; the vendored base file is NOT the base. Card base goreda/gorav main is private (auth prompt; cards forbid private trees); the newest bridge-readable trees are used and named.

EXECUTED on Linux Swift 6.0.3:
- Change: Sources/GorAVSubtitles/SubtitlePlan.swift:
  - SubtitleOverridePolicy enum, one case: force (the row's value).
  - SubtitlePlan gains the stored overridePolicy (nil = no policy, today's behaviour). init and SubtitlePlanProducer.init gain a defaulted overridePolicy parameter, so every existing call site compiles unchanged. The producer's policy is lineage content: every plan of the lineage is issued under it.
  - Style resolution under the policy (all additive, on SubtitlePlan): effectiveOverrideTags(cueIndex:) (force: none reach resolution; nil: the track's reports), droppedOverrideTags(cueIndex:) (force: the track's reported tags; nil: none), droppedOverrideReports (whole plan, track order), resolvedStyleName(for:) (the configured style association R2 names).
  - The track's raw unsupportedOverrides record is unchanged: the tags stay in the identity and the record; under force they no longer reach resolution and are reported as dropped instead.
- CONTENT HASH: the policy enters SubtitlePlanContentID.compute as ONE NEW TRAILING field, appended AFTER every existing field via feedOptText(overridePolicy?.rawValue) (nil feeds the 0 marker, force feeds "force"). Every existing field keeps its position and its meaning. Consequence: a different policy is a different identity, stable within one; identities from before this change shift by the trailing field, once, for all content (stated, per the card).
- Tests: 10 new cases (180- prefix) in the main-tip SubtitlePlanTests.swift: force vs nil contentID differs; stable within force; dropped tags reported per cue (and none for a cue without tags); whole-plan dropped reports; force tags never reach resolution; no-policy tags reach resolution and nothing is dropped; resolved style is the configured association; the policy field differs in compute directly. Existing cases untouched.
- Run (run.log): 54 PASS, 0 FAIL, ALL_CHECKS_PASS, build exit 0, run exit 0 (baseline before the change: 44 PASS 0 FAIL; +10 new).

NOT_RUN: the commands on goreda/gorav main itself (prerequisite: private repo access); gor call-site wiring (gor lane).

Files: SubtitlePlan.swift (whole changed file), SubtitlePlanTests.swift (whole changed test file), run.log.
Secret scan: clean; no private tree path.
