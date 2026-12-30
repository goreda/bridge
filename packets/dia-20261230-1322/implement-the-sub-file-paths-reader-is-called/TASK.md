# implement-the-sub-file-paths-reader-is-called - the app passes a config directory and no subtitle-path list

Block dia-20261230-1322, cut by the croupier on 2026-12-30 at 13:22 +03; card `implement-the-sub-file-paths-reader-is-called`. Module: gor application tree. Size S2. integrator: desk
target tree: `goreda/instinct`, path `archive/gor/Sources/gor`
toolchain: none for the measurement; the build needs the rig
result line: `SUB_FILE_PATHS_OK found=32 config_call_sites=6 list_call_sites=0 measured=chain source=<packet|git|none>`
runnable: yes - `bash packets/dia-20261230-1322/implement-the-sub-file-paths-reader-is-called/run.sh`

**The one sentence this card exists for.** The app knows one way to hand mpv a subtitle file - a configured directory
and a config file inside it - and the chain that builds it has no branch that passes a list of subtitle paths.

## Measured at the base this card pins

One number for the configuration call sites: **6**, all in the app delegate file, at lines 929, 942, 977, 984, 985 and 987.
The C API call sites are **0**. No other file passes a configuration to mpv.

The chain, read end to end: `writableMPVConfigDir()` at 752, the source selection at 770-771, the config file existence
check by lstat at 758-768, the directory copy at 772 and after, the `--config-dir=` argument at 929, and mpv reads the file
itself. In 32 Swift files the tokens `sub-file-paths`, `subFilePaths`, `configuredSubFilePaths` and `sub_file_paths` occur
zero times, and `mpv.conf` occurs only inside the lstat at 758.

So `list_call_sites` is 0 and its measurement is `measured=chain`: the zero is not "the name does not appear", it is that
Swift has no read path for a subtitle-path list. A text match would have given the same zero for a different and weaker
reason, and the two are not the same fact.

## What the card asks for

Build the list where the configured directory is already assembled, and pass it on the same call that carries
`--config-dir=`. Additive: no call site changes what it passes today, and no configuration key is renamed.

## Acceptance

`bash packets/dia-20261230-1322/implement-the-sub-file-paths-reader-is-called/run.sh` prints `SUB_FILE_PATHS_OK` with
`found=32`, `config_call_sites=6`, `list_call_sites` above zero after the change, `measured=chain`, and a `source=` line
saying which tree it read: `source=packet=<path>` when the packet carries its own tree, `source=git=<repo>` when it falls
back to a clone, and `source=none` with a red and a reason when it has nothing to read.

The build is `build=not_run_by_this_packet`. This packet does not run a build and does not say it did.

## Payload, and what it is not

The lab archive this card travels with is `sub-file-paths-base-1310-redacted.tar.gz`, 443,569 bytes, sha256
`66a4b5037d206d6169157163e150a30f4ee7be797e7eb9c52ecea4d996a05f2e`. It carries 46 entries, a `REDACTIONS.txt`, four
marked lines, and its own `SHA256SUMS` reads 37 of 37 with 0 failed. It carries no product file of its own: the app tree
it names is the pinned base, and the file this card would edit is in the product tree, not in the payload.

## Landing condition

Additive only: one call site gains the list argument. No target removed, no target renamed, no platform raised, no
tools-version change, no dependency dropped.
