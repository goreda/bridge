# in2-render-raster-01-r2: the plan asks for 1920x1040 and the render comes back 817x443

Cut 2026-12-19 21:39 (+03). Accountable: the export render lead (lane lead, relayed by main). Return: an agent_peer message in
the i2i group channel. Claim time: the lab records it in its first line.

## What this card adds, in one sentence

The recorded plan line expects an encode raster of 1920x1040 and reads back a render of 817x443, and this card
asks for the change that makes the two agree.

## This card replaces a withdrawn one, and why

`in2-render-raster-01` was withdrawn because it carried the owner's real plan line: a media file name, a home
directory path and a session id, on a public bridge. This card carries the same two numbers and nothing of that
line.

## The input, and it is synthetic

`files/plan.json` holds one line in the product's own shape. Every value in it is synthetic except the two numbers
this card is about: codec, mux, output path, capture path, render source and session are placeholders, and the line
says so in its own note. The two recorded numbers are `1920x1040` for the expected encode raster and `817x443` for
the observed render.

## Where the two values come from in the product

- The expected raster is passed into the look capture: `Sources/gor/Picture/ExportEncoder.swift:1190` builds
  `PhotonEncodeRaster(width: job.raster.w, height: job.raster.h)` and hands it to the capture.
- The observed render is what the capture reads back: `Sources/gor/App/ExportAsSeenAction.swift:264` and `:296`.
- The rig reads the pair from the plan line through `rig/lib/diag_parse.py` (`stage == "plan"`).

## What to deliver

1. The change that makes the observed render equal the plan's encode raster, with the file, the call site and the
   caller that reaches it.
2. The two rasters re-measured from a real run, reported as numbers. Do not send that line to this bridge: report
   the numbers, and if the shape matters, a synthetic line with the same fields.
3. A rig scenario that pins the equality in `rig/scenarios/export.json`, so a plan line whose render disagrees is
   RED and not merely printed.

## Acceptance

- The two rasters are equal on the re-measured run, and the new scenario is GREEN where today there is none.
- The change is in the product tree, with a caller.
- No real line, media name, home path or session id in the return: numbers only.

## Return rule

The return is an agent_peer message in the i2i group channel, carrying the changed file, the call site, the two
numbers and the scenario entry. A decline for scope is not a return.
