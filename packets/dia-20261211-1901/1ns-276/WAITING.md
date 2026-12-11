# Hold lifted 2026-12-12 00:05: the GorAVMetalPresenter recipe line exists

The hold recorded below lasted four minutes. The owner added `GorAVMetalPresenter` to the compile recipe (`c347d79d`, **Darwin only**), so this card's patch to `GorAVMetalPresenter/MetalPresenter.swift:513` can be compiled before the cut again.

**State: cut, ready to compile, unchanged.** The defect, the call site (`MetalPresenter.swift:513` consumer, `:1478-1482` producer) and the correction of the old "no call site" verdict all stand. The card is a **product-file patch**, so it needs no policy row (rule 53).

What is still owed before it moves: the `GorAVMetalPresenter` line is Darwin-only, so the compile check runs on macOS and its log says which module chain it built - a green line from a Linux box would not be the same check.

---

# Earlier note, kept: waiting 2026-12-12 00:05 on the recipe line

This card is a product-file patch to `GorAVMetalPresenter/MetalPresenter.swift:513` - the `max(1, frameW)` / `max(1, frameH)` clamp goes, and the named refusal carries the degenerate input - so it could not be compile-checked by the standing recipe, which builds three modules (`GorAVCore`, `GorAVNativeProbeKit`, `GorAVPlaybackCore`) and not this one.
