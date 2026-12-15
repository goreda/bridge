# in2-6-r2 packet: the seek module at gorav main 935c5c1a, buildable and runnable on Linux

## The one command

    swift run seek-run5-driver

Builds the closure and runs the driver. Exit 0 means every check passed; the driver prints one `RUN5 PASS`/`RUN5 FAIL`
line per check and a final `RUN5 SUMMARY checks=<n> fails=<n>`. A build only is `swift build`.

## What is in the archive

- `Package.swift`: a minimal manifest declaring exactly the compile closure of the seek module.
- `Sources/GorAVCAtomics/`: the three files of that C target, unchanged (the modulemap and its header and source).
- `Sources/GorAVCore/`: the 25 source files the real manifest lists for that target, and only those.
- `Sources/GorAVNativeProbeKit/`: its 5 source files.
- `Sources/GorAVSubtitles/`: the 17 source files the real manifest lists, and only those.
- `Sources/GorAVPlaybackCore/`: all 107 source files, including its two subdirectories, since the real manifest gives
  that target a path and no source list.
- `Sources/seek-run5-driver/main.swift`: the driver, which asserts emitted effects and never a log line.

154 Swift files plus the three C files, taken at gorav main `935c5c1a`. The target dependencies are the ones the real
manifest declares for the seek module: GorAVCAtomics, GorAVCore, GorAVNativeProbeKit, GorAVSubtitles.

## What the driver does

It drives the pinned type through four shapes and asserts the effects:

1. the RUN5 shape: a gate poll that is torn down and not cancelled, with two submissions, no refusals and no missing
   identifiers, and nothing shown, at an elapsed time past the window. Expected: one ring reset, phase re-armed landing,
   no typed mute, no failure; then the first accepted present lands the anchor; then the first audio landing unmutes and
   starts the clock, and the terminal phase is landed.
2. the RUN4 contrast: gate alive, nothing submitted, window elapsed. Expected: a typed failure with the timeout reason and
   still no mute.
3. teardown with nothing presentable. Expected: the named teardown failure, not the timeout.
4. an event tagged with an older generation. Expected: dropped, no effects.

## What is left out, and why

- No CFFmpeg and no GorAVFFmpegAdapter: the seek module does not declare them, and the card is about the seek landing,
  not about decode. Adding them would drag a provider build into a Linux run.
- No Metal, no AppKit, no GorAVMetalPresenter, no GorAVMacShell, no GorAVEmbeddedShell: all above the seek module in the
  layer rule, and all macOS-only.
- No other module's bodies: only the four targets the seek module declares as dependencies.
- No fixtures, no test data, no media: the shape is driven by values, not by files.
- No credentials, no personal data, no fonts, no licensed assets: nothing of that kind is in these modules, and nothing
  outside the module was read for this packet.

## The one thing that is not verified here

The driver is written against the public surface of the pinned type and has never been compiled: this seat has no Swift
toolchain. If it does not build, the failure is the driver, not the module, and the fix is a signature line, not a
behaviour change. Everything else in the archive is byte-identical to the base tree.
