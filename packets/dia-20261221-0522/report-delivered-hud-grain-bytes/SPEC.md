# report-delivered-hud-grain-bytes

Project: gor. Kind: review.
Base: gor 5b41d868

**Which landed card this completes, and which surface it changes.** It completes none, and it changes nothing: it reads what the
delivered bytes carry. `packets/dia-20261219-2245/gor-hud-grain-state-01` asked for the grain HUD state request between
`photon-hud.lua` and `photon-grain.lua`; this card reports whether the bytes the owner received actually contain that wiring and
whether the SDR criterion can go red.

**Scope: read-only.** The lab reads the named files, runs the criterion script, and ships no patch. Nothing is edited.

**The ask, from the owner's own todo `todo-01M9EQ83J5MGMANA762FBBZE6K`** (his live finding, two items): (1) at launch the photon
grain line in the HUD is not visible, the line appears only after grain is turned off and on, and fold/unfold works only after
that; (2) the SDR gamma transition is visibly delayed, the light change is noticeable, not smooth.

**What the desk measured, and what it could not.** The fix is named only in the delivery record. Three copies of `photon-hud.lua`
are readable from this repository, and none of them carries the wiring; the delivered file is named by sha and is not readable
here.

| copy | lines | sha256 | fold-state reset at open | draw at open | grain state request |
| --- | --- | --- | --- | --- | --- |
| bridge mirror `src/gor@5b41d868/Resources/vendor/mpv/scripts/photon-hud.lua` | 854 | `43c5ba2af49d23ef4c2f9e110beb3951a561842ba9c54b3793bf44bf07f9b013` | none: `:284-286` resets only the measure stamp | none: `draw_hud()` at `:217`, `:235`, `:830`, `:842` | 0 |
| `archive/gor/Resources/vendor/mpv/scripts/photon-hud.lua` (goreda/instinct) | 820 | `0902f3b0...` | not measured | not measured | 0 |
| delivered `photon-hud.lua`, `delivery.tsv:740` | 905 | `2752d3b0d4df51c0a8d916631f85fd4f176574f7365c49a24c1bd1731b0e6418` | not readable here | not readable here | not readable here |

The scan scope, named: the 854-line mirror whole, searched for fold-state table assignments (1, at `:143`), open handlers (2, at
`:284` and `:517`), `draw_hud()` calls (5) and grain hud state requests (0). The other two copies were searched for the request
string only. Nothing else was searched; the delivered bytes are outside this desk's reach, and that is the reason for this card.

## What the lab measures, read-only, three things

1. In the delivered `photon-hud.lua` (`2752d3b0d4df51c0a8d916631f85fd4f176574f7365c49a24c1bd1731b0e6418`): `hud_fold_state` is
   reset at launch, so a section that closed in the previous session opens full and fold/unfold works on the first try.
2. In the same file: `draw_hud()` is called at launch, so the HUD appears without toggling grain first.
3. `Tests/Photon/measure_write_step.py` (`f05916ce883d80a332fb643a998f46e2e916bd883ccc9c9f7a8ad813b8451af6`) FAILs when the
   dark-SDR measurement is fed the pre-fix value, so the SDR criterion can go red.

If the delivered bytes cannot be reached, the report says so and stops. Substituting the 854-line copy is not a substitute: it
carries none of the wiring, and its own readings are already in the table above.

## What the report must contain

One line per item - verified, not verified, or not present - with the line numbers in the delivered file; the sha256 of every file
it read and whether it matched `delivery.tsv`; and for the criterion, the command it ran and its exit status.

## What it must not do

No patch, no edit to any file, no launcher, and no claim about how the HUD looks on screen: that stays the owner's eye.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
