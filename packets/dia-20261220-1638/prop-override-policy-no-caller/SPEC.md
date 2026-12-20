# prop-override-policy-no-caller

Project: gor. Kind: measure.

One claim: the subtitle override policy reaches the plan and the content hash, and no product construction site sets it.
`SubtitleController.swift:41` declares `public let overridePolicy: SubtitleOverridePolicy?` and `:43` takes it as an init
parameter; the value is fed into the content ID twice, at `:50` and `:57`, and into the plan text at
`SubtitlePlan.swift:197` (`feedOptText(overridePolicy?.rawValue)`). The product constructs the controller in exactly three
places - `SubtitleSidecarSession.swift:66`, `:96` and `:252` - and all three call `SubtitleController()` with no argument, so
the policy is nil at every one of them. The tests do set it (`subtitle-tests/SubtitlePlanTests.swift:257`, `:264`, `:284`,
`:321`, `:329`), which is how the behaviour is known at all.

## The numbers, each recomputed in this run from the shipped files

| what | value |
| --- | --- |
| `overridePolicy` feeds into the content ID | 2, `:50` and `:57` |
| feeds into the plan text | 1, `SubtitlePlan.swift:197` |
| product `SubtitleController(` construction sites | 3, `:66`, `:96`, `:252` |
| of those, sites passing an argument | 0 |

## What this card does not say

It does not say nil is the wrong default: a player that never overrides styles should leave the policy nil, and nil is what
the parameter's own default is. It says the policy has no product caller, so a reader who sees the type in the module and
the policy threaded through the plan cannot conclude that the player can be configured to force or refuse override styles.
The tests are named because they are the only callers, and a test caller is not a product caller.

The three sources ship whole. Reverse arms: `files/fixture/arm1` makes `:66` pass `.force`, `files/fixture/arm2` removes the
`feedOptText` line from the plan; each must turn its own CHECK red.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
