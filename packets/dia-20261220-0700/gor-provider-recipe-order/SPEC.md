# gor-provider-recipe-order

Project: gor. Kind: guard.

One claim: In `tools/build-export-provider-macos.sh` the single FFmpeg configure call passes 34 flags, `--disable-everything` is the seventh of them, and every component enable except `--enable-ffprobe` comes after it - 27 flags after, including `--enable-videotoolbox` and `--enable-encoder=hevc_videotoolbox` - and the script's verify stage checks exactly two things: the built `ffmpeg -encoders` output names `hevc_videotoolbox`, and `libx265.a`'s strings do not say `noasm`; either failure exits 1.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

`--disable-everything` does not set a default: it unsets every component list at the point configure reads it, so an enable written before it is erased. That is how the measured provider reported encoders x264 and x265 and no videotoolbox while this recipe asked for it. The order is the whole content of the fix, and a later edit that moves one flag back across the line re-breaks it without touching a test.

## What is on the bridge today

Read off the script's own text: one `./configure` invocation, 34 flags, `--disable-everything` seventh, `--enable-ffprobe` the only enable before it, 27 flags after it. The verify stage greps the built `ffmpeg -encoders` for `hevc_videotoolbox` and `libx265.a`'s strings for `noasm`, each with its own `exit 1` arm. The rows file said 33 flags and sixth; measured, it is 34 and seventh, and the card carries the measured pair.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `RECIPE_OK flags=34 disable_everything=7 enables_before=1 after=27 verify=2`, exit 0.
- Red: `--enable-videotoolbox` moved to before `--disable-everything` in a copy that is green first - the one edit the comment above the call says erases the flag -> `ENABLE_BEFORE --enable-ffprobe,--enable-videotoolbox`, `RECIPE_FAIL flags=34 disable_everything=8 enables_before=2 after=26 verify=2`, exit 1.
- The count base is flags of that one invocation: `34` flags, of which `27` sit after `--disable-everything`, and `verify=2` counts the two verify conditions, each with its own exit arm. A flag count alone would not show the order, and the order alone would not show a flag that was dropped, so both are printed and both are asserted.
- The red arm starts from a green copy: the tree as it stands is green, so the copy it moves one thing in is that same tree copied whole.
- `run.sh` prints `ALL_CHECKS_PASS n=4`, printing each case's captured lines and observed exit status, and proves the copy green before it tampers.

## Limits

The scope is the order of the flags in the script's text; nothing here builds the provider, so a flag that configure would still reject passes.

## Pin candidate

- `snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5/archive/gor/tools/build-export-provider-macos.sh:54` anchor `--disable-everything` - the line of the configure call the order is measured against

Pin generation stays with ops; this is the candidate, read off the tree named above.
