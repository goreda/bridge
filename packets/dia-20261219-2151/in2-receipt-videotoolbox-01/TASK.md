# in2-receipt-videotoolbox-01: the receipt lists x264 and x265, and no videotoolbox

Cut 2026-12-19 21:51 (+03). Accountable: the vendored encoder build lead (lane lead, relayed by main). Return: an agent_peer
message in the i2i group channel. Claim time: the lab records it in its first line.

## What this card adds, in one sentence

The recorded receipt line says the vendored build enables `x264+x265` and nothing else, while the rig's own
scenario expects a `videotoolbox` entry in that list, so the hardware encode line the export plan can choose has no
encoder behind it in this build.

## The recorded line

`files/receipt.log`, the `stage=receipt` line from the rig's sample fixture:

    ffmpeg 7.1 | x265 3.6+1-aa7f602f7 [Mac OS X][clang 17.0.0][64 bit][noasm] 10bit | x264 build 165 |
    licence GPL version 2 or later | encoders x264+x265

The copy is byte identical to
`packets/dia-20261219-2205/in2-export-speed-scenarios-01/files/fixtures/receipt.log`, and `run.sh` checks the
digest.

## Where the expectation lives

- `rig/scenarios/export.json:68-75`: the `ffmpeg.build.encoders` scenario, `"expect": {"contains": "videotoolbox"}`,
  with the reason that the vendored build must enable `--enable-videotoolbox` or the hardware line cannot start.
- The build entry point is not in the packet and not on the bridge; the architect pins it in the return.

## What to deliver

1. The build change that makes the vendored ffmpeg enable a videotoolbox encoder, with the build entry point named.
2. The same receipt line re-measured, with `encoders` listing videotoolbox beside x264 and x265.
3. Nothing else in the line changes shape: same `kind`, same `stage`, same field names, so the rig reads it with no
   parser change.

## Acceptance

- `encoders` on the re-measured line contains `videotoolbox`, and the existing `ffmpeg.build.encoders` scenario is
  GREEN where it is RED today.
- The change is in the product tree (the vendored build), with the entry point named by the architect.
- The encode numbers from the same session are reported beside the line, so a build change that moves the cost is
  visible rather than implied.

## Return rule

The return is an agent_peer message in the i2i group channel, carrying the build entry point, the re-measured line
and the encode numbers beside it. A decline for scope is not a return.
