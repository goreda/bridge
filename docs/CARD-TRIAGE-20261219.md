# Card triage, 2026-12-19 23:2x +03 (block 2494 section 4)

The rule applied, quoted from the block: "Withdraw tonight's pinned cards whose ask is 'confirm two
log lines agree' or 'show the failure path' and nothing more. They are measurement chores. Keep a card
only if it is the first step of an owner ask, and rewrite it in the new shape naming that ask."

Cards cut tonight after 21:00 +03: 47 card directories, of which 16 withdrawn and 31 kept.
The kept cards still carry the pin table; the new-shape header (owner ask with its date, product and
delivery sha, owner-visible result, hints, what not to break) is the next pass on this file, and each
kept card names the owner ask it serves in the table below so that pass cannot drift.

## Withdrawn (16)

| card | reason |
| --- | --- |
| packets/dia-20261219-2128/1ns-kni-force-span-01 | the ask is a forced span that moves exactly one line - a probe of the dump, not a product step |
| packets/dia-20261219-2128/1ns-kni-identity-chain-01 | the ask is a receipt block on a synthetic glyph - a measurement chore |
| packets/dia-20261219-2128/1ns-kni-measure-lines-01 | the ask is to read two measurement lines off a dump - a measurement chore |
| packets/dia-20261219-2132/1ns-kni-dump-parity-01 | the ask is 'two dumps, line for line' - the measurement chore 2494 section 4 names |
| packets/dia-20261219-2133/1ns-kni-census-order-01 | the ask is the same census in a different order - a measurement chore |
| packets/dia-20261219-2141/1ns-kni-force-span-02 | re-cut of the same probe after its red arm measured a label, not geometry; still a probe |
| packets/dia-20261219-2141/1ns-kni-measure-lines-02 | re-cut of the same line-reading chore |
| packets/dia-20261219-2151/1ns-kni-fitdump-order-01 | the ask is whether a dump follows span order - a measurement chore |
| packets/dia-20261219-2225/gor-cut-gamma-nit-01 | the ask is 'name the gamma and the NIT in a cut line' - a measurement chore, not a step of an owner ask |
| packets/dia-20261219-2240/gor-aul12-retention-proof-01 | the ask is to show a failure path naming retention - no owner ask behind it |
| packets/dia-20261219-2240/gor-sdr-gamma-smoothness-01 | the ask is to judge a transition by a step criterion or a duration - a measurement chore |
| packets/dia-20261219-2245/gor-cut-gamma-nit-01 | same card, re-cut for 1ns; withdrawn with its first cut |
| packets/dia-20261219-2300/gor-cut-line-fields-01 | the ask is to confirm a cut line carries re-derivable fields - a measurement chore |
| packets/dia-20261219-2310/gor-cost-lines-agree-01 | the ask is literally 'two log lines agree' - the measurement chore 2494 section 4 names |
| packets/dia-20261219-2310/gor-frame-attribution-01 | the ask is to attribute each stage's time in the cost line - a measurement chore |
| packets/dia-20261219-2310/gor-retention-conditions-01 | the ask is to make three conditions distinguishable in an emitted line - a measurement chore |

## Kept (31), with the owner ask each serves

| card | owner ask |
| --- | --- |
| 1ns-kni-degenerate-spans-01 | K5 the measured set |
| 1ns-kni-raw-ring-scale-01 | K3 ring collapse |
| 1ns-kni-ring-tolerance-01 | K3 ring collapse |
| 1ns-kni-span-census-01 | K5 the measured set |
| 1ns-kni-span-census-02 | K5 the measured set |
| gor-bright-fade-01 | G4 fade path |
| gor-deadband-step-01 | G4 ramp step floor |
| gor-encoder-send-return-01 | G2 encoder send result |
| gor-export-speed-01 | G2 export speed |
| gor-fade-completion-01 | G4 fade completion |
| gor-fade-ease-reach-01 | G4 fade reaches its target |
| gor-hud-answer-latency-01 | G4 HUD answer |
| gor-hud-grain-state-01 | G4 HUD state |
| gor-q-clamp-01 | G4 quantiser clamp |
| gor-rgba64-entry-01 | G2 the sized rgba64 entry |
| gor-sdr-gamma-write-01 | G4 SDR gamma write path |
| gor-toggle-keys-01 | G4 toggles |
| gor-writer-order-01 | G4 writer order |
| in2-export-plan-encoder-01 | G2 what the plan asked for against what the encoder opened |
| in2-export-speed-scenarios-01 | G2 the rig scenarios that decide the budgets |
| in2-frame-wall-01 | G2/G6 wall per frame |
| in2-frame-wall-01-r2 | G2/G6 wall per frame |
| in2-grain-scale-01 | G2 export plan (three heights for one grain scale) |
| in2-grain-scale-01-r2 | G2 export plan (grain scale) |
| in2-readback-cost-01 | G2 export speed |
| in2-receipt-videotoolbox-01 | G2 the videotoolbox path the owner asked for |
| in2-render-cost-01 | G2 export speed |
| in2-render-raster-01 | G2 export speed (raster 1920x1040 against 817x443) |
| in2-render-raster-01-r2 | G2 export speed (raster) |
| in2-sws-convert-01 | G2 export speed (sws 9.1 ms against a 5 ms ceiling) |
| in2-x265-noasm-01 | G2/G6 the vendored encoder build |

Counts are card directories, not distinct card ids: three cards were cut twice tonight and one
three times, and a re-cut directory is counted where it sits. Every withdrawal is one file,
WITHDRAWN.md in the card directory, and is reversible by deleting that file.
