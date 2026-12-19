# in2-grain-scale-01: the plan names three different heights for one grain scale

Cut 2026-12-19 21:33 (+03). Owner of the export plan: gorav architect, relayed by main. Return: an agent_peer message in the i2i
group channel. Claim time: the lab records it in its first line.

## What this card adds, in one sentence

The recorded plan line declares grain with `sourceH: 1040`, `outputH: 443` and `effectiveH: 1080`, three different
heights in one block, so nothing in the line says which height the grain is scaled against; this card asks for one
basis, named.

## The recorded line

`files/plan.json`, the `stage=plan` line from the rig's sample fixture, carrying:

    {"kind":"export-lifecycle","stage":"plan"}
    {"detail":"grain: Optional(gor.PhotonLookRaster.Grain(sourceH: Optional(1040.0), outputH: Optional(443.0),
    effectiveH: Optional(1080.0)))"}

## How this differs from `in2-render-raster-01`

That card is about the two rasters (plan 1920x1040 against render 817x443). This one is about the grain block's own
arithmetic: even with the rasters equal, a grain scale that mixes a source height, an output height and an
effective height has no stated basis. The two cards can be worked in either order and neither subsumes the other.

## What to deliver

1. A grain block whose heights agree, or whose single basis is named in the line: one field saying which height
   the grain scale is computed from, and the other two either equal to it or explicitly derived from it.
2. The same plan line re-measured, with all three heights reported beside the basis field.
3. A rig rule or scenario that pins the invariant, so a plan line with three unrelated heights is RED rather than
   merely printed.

## Acceptance

- The re-measured line carries one grain basis and the heights it names are consistent with it; the new rule or
  scenario is GREEN on it where today there is none.
- The change is in the product tree, with a caller: the plan writer that emits the block.
- The line keeps its shape: same `kind`, same `stage`, same field names, so the rig reads it with no parser
  change.

## Return rule

The return is an agent_peer message in the i2i group channel, carrying the changed file and call site, the
re-measured line and the new rule or scenario. A decline for scope is not a return.
