# sub-ass-override-unwired

Project: gor. Kind: feature. This follows `prop-override-policy-no-caller`, which measured the gap; this card is the work.

One claim: the vendor config forces the override behaviour and the product never reads it. The shipped mpv config carries
`sub-ass-override=force` at `mpv.conf:77`, the module documents that option in seven places, and every one of those seven is a
comment or doc comment - no executable line in the gor sources names the option. The policy it should set exists:
`SubtitleController.init(overridePolicy:)` at `SubtitleController.swift:43` defaults it to nil, and the three product
construction sites at `SubtitleSidecarSession.swift:66`, `:96` and `:252` all call `SubtitleController()` with no argument.

## What the card asks for

1. The option is read once, where the config is read, and becomes a `SubtitleOverridePolicy` value.
2. That value reaches the controller at the three construction sites, so a config that says `force` produces a controller with
   `.force` and a config that says nothing produces nil.
3. A test that the configured value reaches the plan: the same track under `force` and under nil produces the two plan hashes
   the module already computes.

## The numbers, each recomputed in this run from the shipped files

| what | value |
| --- | --- |
| the vendor config line | `mpv.conf:77`, `sub-ass-override=force` |
| mentions of the option in the gor sources | 7, all comments |
| executable mentions | 0 |
| product construction sites | 3, `:66`, `:96`, `:252` |
| of those, sites passing a policy | 0 |

## What this card does not say

It does not say the force policy is the right default, and it does not ask for the behaviour to change: the plan already
honours a policy when it is given one, and the tests already set it by hand. It says the configured value has no path into the
product, so the config line is documentation of an intention rather than a setting.

The three sources ship whole and the scan is desk-run over the 388-file source tree at `bea7bd8d`. Reverse arms in
`files/arms.tsv`: `arm1` adds an executable read of the option, `arm2` removes the config line.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
