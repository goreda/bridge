# latest-gate-has-no-counts

Project: gor. Kind: guard.

One claim: the gate that ships in the tree named `snapshots/LATEST` has no counts mode, and it does not reject the flag
either. On a clean fixture it passes; pass it the flag the sibling gate defines and it turns PASS into FAIL with two
violations naming a directory called `--counts` that does not exist, and prints no counts at all. The sibling snapshot
`bea7bd8d` carries gate v6, which answers the same flag with one tab row per owned finding.

## Measured, this run, on the shipped fixtures

| call | exit | what came out |
| --- | --- | --- |
| v5 on `fixture-clean` | 0 | `check-structure: PASS` |
| v5 `--counts` on `fixture-clean` | 1 | 2 violations about `<cwd>/--counts`, 0 count rows |
| v6 `--counts` on `fixture-clean` | 0 | no rows, no violations |
| v6 `--counts` on `fixture-broken` | 0 | `Sources/gor/Media/ProbeUser.swift<TAB>HEADER<TAB>1` |

The two gates sit at `tools/check-structure.sh` in sibling snapshot trees, both under `snapshots/`. v5's line is
committed at 2026-11-23 01:25:22 +0300, v6's at 2026-12-20 06:56:37 +0300. So the flag exists in the newer gate beside
the tree named latest, and the tree named latest has no way to produce the measurement the flag asks for.

## Why this is not a usage error

A tool that does not know a flag should say so. This one treats `--counts` as a root path: `v5` builds `roots` from every
argument, so the flag becomes `<cwd>/--counts`, a directory that does not exist, and the checker reports it as a tree
with a missing station table and nothing checked in it. The run then fails for two reasons that have nothing to do with
the code under test. A caller who pipes that output and reads the exit code learns that the tree is red, and learns
nothing about which rule produced it.

## Scope, stated

This card does not decide which gate the lab should run, does not claim that v6's counts are right, and says nothing
about the product tree the LATEST snapshot carries. It is about one interface: whether asking the shipped gate for owned
per-rule counts gets counts, gets an error, or gets a false red.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
