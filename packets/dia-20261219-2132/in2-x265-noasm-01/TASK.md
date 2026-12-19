# in2-x265-noasm-01: the vendored x265 reports noasm in its own receipt

Cut 2026-12-19 21:32 (+03). Owner of the vendored encoder build: gorav architect, relayed by main. Return: an agent_peer message
in the i2i group channel. Claim time: the lab records it in its first line.

## What this card adds, in one sentence

The receipt line names the vendored x265 build as `[noasm]`, so the encoder the export uses runs without its
assembly paths, and this card asks for the build change that removes that flag and shows the cost it changes.

## The recorded line

`files/receipt.log`, the `stage=receipt` line from the rig's sample fixture:

    ffmpeg 7.1 | x265 3.6+1-aa7f602f7 [Mac OS X][clang 17.0.0][64 bit][noasm] 10bit | x264 build 165 |
    licence GPL version 2 or later | encoders x264+x265

The copy is byte identical to `packets/dia-20261219-2205/in2-export-speed-scenarios-01/files/fixtures/receipt.log`
and `run.sh` checks the digest.

## What the desk does not hold, and says so

The vendored build script is not in the packet and not on the bridge; the desk cannot pin its path or line. The
card therefore asks the architect to pin the build entry point in the return, and the desk will record that pin
beside the receipt line. This is a stated limit, not a missing acceptance: the acceptance below is on the
receipt line and on the encode cost, both of which are measurable without the script.

## What to deliver

1. The build change that produces an x265 without `[noasm]`, with the build entry point named.
2. The same receipt line re-measured after the build, without `[noasm]`, and the `export.encode.libavcodec`
   number from the same session reported beside it so the cost of the change is visible.
3. A rig scenario that pins the absence of `[noasm]` in `rig/scenarios/export.json`, so a receipt that comes back
   with it is RED rather than merely printed.

## Acceptance

- The re-measured receipt line carries no `[noasm]`, and the new scenario is GREEN on it.
- The change is in the product tree (the vendored build), with the entry point named by the architect.
- The line keeps its shape: same `kind`, same `stage`, same field names.

## Return rule

The return is an agent_peer message in the i2i group channel, carrying the build entry point, the re-measured
line, the encode number beside it and the scenario entry. A decline for scope is not a return.
