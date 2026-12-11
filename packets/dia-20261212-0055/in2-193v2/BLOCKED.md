# 193 blocked 2026-12-12 01:15: the type it was going to declare already exists in the tree, and its source is in no tree the desk holds

**What ops measured:** `Sources/GorAVPlaybackCore/ColorStage.swift:50:13: invalid redeclaration of 'SaturationSelection'`, then `StageGeometry.swift:203:61: 'SaturationSelection' is ambiguous for type lookup`. The product tree already carries `public struct SaturationSelection` at **`StageGeometry.swift:177`** with `selectSaturation` at **`:203`** - brought by the merged HDR StageGeometry card, which landed before this card's base.

**So the rule for this card changes:** 193 does not define `SaturationSelection` and does not define its own refusal. It **uses the one in `StageGeometry`** and its only job is the `ColorStage` side: bind the reading and the refusal to `DisplayTarget.saturation`, so `ColorStage.plan`'s `:236` consumer gets a value the module's own band accepts.

**Why the desk cannot finish it from here:** both trees it holds carry an 80-line `StageGeometry.swift` with no `SaturationSelection` at all (`packets/dia-20261211-0040/.../GorAVPlaybackCore/StageGeometry.swift` and `snapshots/main-bytes/gorav-1351be55-modules/.../StageGeometry.swift`, both 80 lines, zero hits for the name). The compiled tree's copy is longer and newer than either. Writing a binding against an API the desk has not read would be inventing product code, which is the one thing this chain has not done.

**What is needed, and it is one file:** `Sources/GorAVPlaybackCore/StageGeometry.swift` at the tree ops compiles (or lines 160-215 of it). With it the card is a small patch: call the existing `selectSaturation`, map its refusal to the `ColorStage` side, and assert in tests that the value lands in the plan.

**The diagnostic guidance is corrected in every packet of this chain.** No packet predicts the diagnostic text any more: they say "at least one diagnostic" and record the one that was actually measured. 193's A-run measured `has no member 'select'`, not `cannot find in scope`, because the type does exist in the tree - the prediction was wrong in the direction that matters, since it assumed the type was absent.
