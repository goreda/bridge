# s2-rule-a-discriminators

Project: gor. Kind: measure, extending `s2-rule-a`.

1ns's review of `s2-rule-a` found the hole: the four fixtures were all MPV, so none exercised the GorAV half of the
exemption and none had a readable `Engine:` line inside a broken 4-line header. Those are exactly the two cases that separate
the chosen rule from the rejected one, and a fixture set that cannot tell them apart is not evidence for the choice.

This packet adds them, with a control beside each, and re-measures 23 / 11 / 8 in its own run instead of quoting.

## The four discriminating fixtures

| fixture | before | header-bound | declaration-only | what it settles |
| --- | --- | --- | --- | --- |
| `Engine: gorav`, imports GorAV | fires | silent | silent | the GorAV half of the exemption exists at all |
| `Engine: mpv`, imports GorAV | fires | fires | fires | per engine: `mpv` does not cover a GorAV import (A versus B) |
| `Engine: both`, readable, header broken on line 2 | fires | **fires** | **silent** | header-bound versus declaration-only |
| `Engine: both`, readable, valid header (control) | fires | silent | silent | a fixture that never fires cannot pass |

The third row is the one that matters: it is the same shape as the two real files that stay in the 11. The fourth row is its
control - same file, header repaired, and the rule goes quiet, which proves the fire in row three comes from the broken
header and not from the rule being unable to exempt anything.

## The numbers, in this run

Run against the 20 files that carry S2 today: 23 before, 11 under the chosen header-bound rule, 8 under the rejected
declaration-only one. Same three gates, same file list, measured here rather than carried over.

## Why those two files stay, and it is not the Engine line

`App/AppDelegate-Menu.swift` and `Controller/PPController-Crop.swift` both declare `Engine: both` on line 4 and both fail the
header earlier than that: the header pattern's file-stem group is `[A-Za-z0-9_.+]+`, which allows no hyphen, so
`// App/AppDelegate-Menu.swift` never parses. Their Engine line is readable and their header is not, which is precisely the
case the header-bound reading keeps red and the declaration-only reading would clear.

That also names a second gap in the same pattern as the hyphen-topic defect carded earlier: v6 allows a hyphen in the topic
token and not in the file stem, and the tree has hyphenated file names.

## What this card does not do

It does not change the rule, does not move the two files, and does not re-open the ruling. It supplies the evidence the
ruling was missing and states the mechanism that keeps those two files in the count.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
