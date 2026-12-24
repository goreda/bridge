# rust-check - the rig's Rust lane

The rig was built for the Mac's side of the house: Swift against stub declarations, diag packages
replayed, overlay geometry from recorded traces. A Rust target needs none of that. It builds from
source on Linux with a toolchain that is a version number rather than a platform, so the honest rig
for it is a build that names its compiler, its inputs and its own blind spots.

    rig/rustcheck --tree <engine-tree> --package kni-pipeline --lane paul136 \
                  --manifest core/tests/fixtures/paul136/run-iou.txt --style-id PaulNew-Regular

One line out:

    rustcheck provenance tree=... files=... sha256=... lock=... vendor=... toolchain=rustc-1.100.1 target=x86_64-unknown-linux-gnu jobs=2 profile=release
    rustcheck verdict built_pkgs=31 members=5 built_members=5 skipped=0 warnings=0 errors=0
    rustcheck boundary a green here is a Linux build of the declared members; it is not a test run, not a Mac build, and not a measurement of any glyph
    rustcheck lane paul136 iou summary all total=133 measured=132 failed=0 excluded=1 mean=0.988056385 median=0.988114624 min=0.969553664 target=NA below_target=NA

## What it proves

- Every crate in the workspace's declared member list compiles with the pinned compiler, on this
  machine, from these bytes.
- The crates that were not built are named in the verdict. A member with no artifact is `skipped` and
  the verdict carries its name; it is never counted as green.
- The lane, when asked for, ran and printed the engine's own summary line.

## What it does not prove

- That the tests pass. `cargo build` is not `cargo test`, and this lane does not run tests.
- That a target outside the member list exists. The member list is read from the root `Cargo.toml`;
  a crate that is not declared there is outside the measurement, and the verdict says how many
  members it saw.
- That a Mac build would be green, or that anything on the Mac behaves as this machine does.
- That a lane number is a product result. The lane prints the engine's own `iou.tsv` summary; what that
  number is a ruler for is the engine's record's business, not this script's.

## Preconditions

- **Toolchain.** Pinned at `1.100.1`, installed under `$RUST_CHECK_HOME` (default
  `~/.rust-check/rust-1.100.1`). `cargo` on `PATH` is not used: the same source under two compiler
  versions is two results. The installer is fetched once from the pinned rustup URL; set
  `RUST_CHECK_HOME` to a staged toolchain to run with no network.
- **A lockfile.** No `Cargo.lock`, no run: a build that resolves fresh is not reproducible.
- **Crates.** Either the network, or a vendor set staged by `rig/rust-check/vendor.sh` and passed with
  `--vendor` plus `--offline`. The vendor manifest's sha256 travels in the provenance line.
- **A complete tree.** The engine's `pipeline` crate has path dependencies outside
  `source/native/engine` (`engine-src/kni_planner`, `engine-src/kni_bridge`,
  `engine-src/kni_rows44_51` in `goreda/kni`). A partial tree fails at manifest load, which is the
  honest failure; it does not fall back to a prebuilt binary.

## Measured run

2026-12-24 04:14-04:19, this machine, from `goreda/kni` sources:

| quantity | value |
| --- | --- |
| toolchain | rustc 1.100.1 (20ddd0171 2026-11-25), stable, minimal profile |
| workspace members | 5 (core, metrics, learning, pipeline, master) |
| path crates from `engine-src` | 3 (kni_planner, kni_xheight_bridge, kni_rows44_51) |
| packages with an artifact / members skipped | 31 / 0 (dependencies included in the first count) |
| build time | 1 m 14 s at `--jobs 2`, 2 cores |
| binary | `target/release/kni-pipeline`, 12,699,280 B, sha256 starts 96f985a30aeb00a9 |
| lane | paul136, 133 rows, 132 measured, 0 failed, 1 excluded (.notdef, assembly-only-no-source-tile) |
| lane mean / median / min | 0.988056385 / 0.988114624 / 0.969553664 |
| lane time | 72 s at `--jobs 2` |

The lane needs `--allow-partial`: the manifest has no `.notdef` row, and the engine refuses a full run
without notdef pixel evidence (`bad_notdef::MissingPixelEvidence`). The exclusion is the engine's own
declared state, not a flag this lane invented.

## The tree hash excludes the engine's heartbeat

A lane run writes `kni-run-heartbeat.txt` into the tree root, so a tree hashed after a run differs
from the same tree hashed before it. The hash excludes that file by name and the exclusion is
declared here rather than discovered later: the heartbeat is a timestamp, not source, and a run
identity that moves when a timestamp moves is not an identity.

## The vendor set is the run's inputs

`vendor.sh` writes `MANIFEST.txt` with the file count, byte size, tree sha256, the lockfile sha256 and
the cargo version that staged it. `rustcheck` prints that file's sha256 in its provenance line. A run
without a vendor set prints `vendor=none`, which is a fact about the run and not a defect: it means
the crates came from the registry at run time.
