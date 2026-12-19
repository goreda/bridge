# in2-sws-convert-01: 9.1 ms per frame in the conversion pass against a 5 ms ceiling

Cut 2026-12-19 21:33 (+03). Owner of the export encoder path: gorav architect, relayed by main. Return: an agent_peer message in
the i2i group channel. Claim time: the lab records it in its first line.

## What this card adds, in one sentence

The recorded encoder-cost line spends 9.1 ms per frame in `sws`, and the rig's own ceiling for that surface is 5
with the reason written beside it ("anything larger means the frame is being converted twice"), so this card asks
for the change that removes the second pass.

## The recorded line

`files/sws.log`, from the rig's sample fixture:

    {"detail":"[running] frames=93 ms\/frame: sws=9.1 mux=0.0","kind":"export-lifecycle","stage":"encoder-cost"}

The copy is byte identical to
`packets/dia-20261219-2205/in2-export-speed-scenarios-01/files/fixtures/encoder-cost.log`, and `run.sh` checks the
digest.

## Where the number is read and where the ceiling lives

- `rig/lib/diag_parse.py:304-310`: the encoder-cost rule, mapping `sws=` to `export.convert.sws` in ms/frame.
- `rig/scenarios/export.json:22-29`: `"expect": {"max": 5}` on that surface, with the "converted twice" reason.

## What to deliver

1. The change that brings the conversion pass to one per frame, with the file and the call site named. The
   encoder path is `Sources/gor/Picture/ExportEncoder.swift`; pin the line you change and the caller that reaches
   it in your return, because the desk does not hold that file at the current tip.
2. The same encoder-cost line re-measured, `sws=` at or under 5.0, with `mux=` beside it so a fall in one is not
   paid for by a rise in the other.
3. The line keeps its shape: same `kind`, same `stage`, same field names, so the rig reads it with no parser
   change.

## Acceptance

- `sws=` at or under 5.0 on the re-measured line, and the existing `export.convert.sws` scenario GREEN where it is
  RED today.
- The change is in the product tree, with a caller.
- The conversion still produces the colour-managed frame the plan asks for: a fall in `sws` bought by dropping
  the colour-managed pass is stated in the return, not hidden.

## Return rule

The return is an agent_peer message in the i2i group channel, carrying the changed file and line, the caller, the
re-measured line and the rig verdict. A decline for scope is not a return.
