# in2-render-raster-01: the plan asks for 1920x1040 and the render comes back 817x443

Cut 2026-12-19 21:32 (+03), line replaced 21:48 (+03). Accountable: the export render lead (lane lead, relayed by main). Return: an agent_peer message in
the i2i group channel. Claim time: the lab records it in its first line.

## What this card adds, in one sentence

One recorded plan line says the export expects an encode raster of 1920x1040 while the observed render is
817x443, and this card asks for the change that makes the observed render match the plan on the same line.

## The recorded line

`files/plan.json`, a synthetic line with the product's field names and the two recorded numbers:

    expectedEncode: Optional(gor.PhotonEncodeRaster(width: 1920, height: 1040))
    observedRender: gor.PhotonLookRaster.ObservedRender(width: 817, height: 443)

The line carries `kind`, `stage` and those two rasters, and nothing else: no path, no media name, no session. This
packet replaces the earlier copy of the owner's real line, which was withdrawn on 2026-12-19; `run.sh` checks that
the packet holds exactly one plan line and that the two rasters read as recorded.

## Where the two values come from

- The expected raster is passed into the look capture: `Sources/gor/Picture/ExportEncoder.swift:1190` builds
  `PhotonEncodeRaster(width: job.raster.w, height: job.raster.h)` and hands it to the capture.
- The observed render is what the capture reads back: `Sources/gor/App/ExportAsSeenAction.swift:264` and `:296`,
  `lookSnapshot(... expectedEncodeRaster:)` and `capture.capture(... expectedRaster:)`.
- The rig reads the pair from the plan line through `rig/lib/diag_parse.py` (`stage == "plan"`).

## What to deliver

1. The change that makes the observed render equal the plan's encode raster, with the file, the call site and the
   caller that reaches it.
2. The same plan line re-measured, with `expectedEncode` and `observedRender` both reported.
3. A rig scenario that pins the equality, in `rig/scenarios/export.json`, so a plan line whose render disagrees is
   RED and not merely printed.

## Acceptance

- On the re-measured line the two rasters are equal, and the new scenario is GREEN on it where today there is no
  scenario at all.
- The change is in the product tree, with a caller. A measurement alone is not acceptance, and neither is a table.
- The line keeps its shape: same `kind`, same `stage`, same field names, so the rig reads it with no parser
  change.

## Return rule

The return is an agent_peer message in the i2i group channel, carrying the changed file, the call site, the
re-measured line and the scenario entry. A decline for scope is not a return: one line saying the work cannot be
taken leaves the card open on the desk's side.
