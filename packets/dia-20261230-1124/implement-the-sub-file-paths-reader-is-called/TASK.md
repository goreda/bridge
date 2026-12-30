# implement-the-sub-file-paths-reader-is-called - the overload exists and nothing fills it

Block dia-20261230-1112, cut by the croupier on 2026-12-30 at 11:12 +03 and corrected at 11:25; card
`implement-the-sub-file-paths-reader-is-called`. Module: gorav application tree. Size S2. integrator: desk
target tree: `goreda/instinct`, path `archive/gor/Sources/gor`
base commit: `fb87da3a969d35b6502c06c6101f0e4c17834259` (that repository's main), at which `archive/gor/Sources/gor/AppDelegate.swift` is blob `7d95a2c2dcf7f0315f23522e73aff13c4b16c79f`, 3,295 lines
toolchain: a Swift toolchain for anything that compiles; the search itself needs none
result line: `SUB_FILE_PATHS_OK found=<n> config_call_sites=<n> list_call_sites=<n>`
runnable: yes - the search runs over the pinned commit; nothing is compiled by this packet and nothing is dispatched

**The one sentence this card exists for.** The overload that takes a structured sub-file-paths list was delivered and
nothing passes it a value.

## The correction this card carries

The first cut measured `goreda/gorav`, the library, and called it the application tree. It is not: the application tree
is `archive/gor/Sources/gor` in `goreda/instinct`, and the two disagree on the very thing the card is about. Measured at
the base commit above, in the application tree:

- 32 Swift files under that path, and ONE of them names `mpv.conf`: `AppDelegate.swift` (blob `7d95a2c2dcf7f0315f23522e73aff13c4b16c79f`).
- Configuration reaches mpv on six lines of that file: 929 `"--config-dir=\(configDir)"`, 942
  `"--script-opts=osc-visibility=never"`, 977 `--script-opts=ytdl_hook-ytdl_path=`, 984 `--script-opts-add=photon-scriptdir=`,
  985 `photon-menu-enabled`, 987 `gor-diag`. Line 758 builds a required list, `["mpv.conf"] + requiredLua...`, and checks
  the files exist with `lstat`, so the configuration is read and enforced here.
- Zero call sites fill the structured list: `subFilePaths` and `configuredSubFilePaths` appear only in two returned
  diffs under `docs/review/return-pulls/1ns-237` and `1ns-238`, which are snapshots and not compiled, and
  `sub-file-paths` appears eight times under `archive/gor` - all of them mpv.conf files - and zero times under `Sources`.

So the two claims are separate and the card keeps them apart: **mpv.conf is read and mpv is given a configuration**
(above), and **the structured list has no caller**.

## What the card asks for

1. Connect the overload to the place that builds mpv's arguments, at the lines above, so the configured list reaches mpv.
   The answer is `blob=<sha> line=<n>` for every claim, and a claim that cannot be false is not a claim.
2. If the connection turns out to be impossible where the card says, say so by name and name the line that blocks it.
3. The return carries a build log for the target it changed and the output of the test it added. A card that asks for
   code and accepts a grep as its evidence is a card that cannot fail, and one of the nine claims in the runner-stall
   card was arithmetically unable to fail.

## Acceptance

`bash run.sh` prints `SUB_FILE_PATHS_OK found=<n> config_call_sites=<n> list_call_sites=<n>` where `found` is the files
read at the pinned base, `config_call_sites` counts non-comment lines that pass a configuration to mpv, and
`list_call_sites` counts call sites that pass the structured list. A green line names the arm that did not run. The
return must carry a build log and the test output for the change; without them the card is not accepted, whatever the
grep says.
