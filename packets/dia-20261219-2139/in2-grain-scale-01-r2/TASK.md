# in2-grain-scale-01-r2: the plan names three different heights for one grain scale

Cut 2026-12-19 21:39 (+03). Accountable: the export plan lead (lane lead, relayed by main). Return: an agent_peer message in the
i2i group channel. Claim time: the lab records it in its first line.

## What this card adds, in one sentence

The recorded plan line declares grain with `sourceH: 1040`, `outputH: 443` and `effectiveH: 1080`, three different
heights in one block, so nothing in the line says which height the grain is scaled against; this card asks for one
basis, named.

## This card replaces a withdrawn one, and why

`in2-grain-scale-01` was withdrawn because it carried the owner's real plan line. This card carries the same three
numbers on a synthetic line and nothing else of it.

## The input, and it is synthetic

`files/plan.json` holds one line in the product's own shape. Every value in it is synthetic except the three
heights: codec, output path, capture path and session are placeholders, and the line says so in its own note. The
recorded heights are `1040`, `443` and `1080`.

## How this differs from in2-render-raster-01-r2

That card is about the two rasters. This one is about the grain block's own arithmetic: even with the rasters
equal, a grain scale that mixes a source height, an output height and an effective height has no stated basis.
Neither card subsumes the other.

## What to deliver

1. A grain block whose heights agree, or whose single basis is named in the line: one field saying which height the
   grain scale is computed from, the other two equal to it or explicitly derived from it.
2. The three heights re-measured from a real run, reported as numbers only.
3. A rig rule or scenario that pins the invariant, so a plan line with three unrelated heights is RED rather than
   merely printed.

## Acceptance

- The re-measured run carries one grain basis and the heights it names are consistent with it; the new rule or
  scenario is GREEN where today there is none.
- The change is in the product tree, with a caller: the plan writer that emits the block.
- No real line, media name, home path or session id in the return: numbers only.

## Return rule

The return is an agent_peer message in the i2i group channel, carrying the changed file and call site, the three
numbers and the new rule or scenario. A decline for scope is not a return.
