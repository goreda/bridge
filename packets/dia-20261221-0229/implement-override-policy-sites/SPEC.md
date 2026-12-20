# implement-override-policy-sites

Project: gor. Kind: change.

The ask, from the `pass-the-override-policy` return (21:53): ship the wiring the card asked for, with the lab's correction.
`SubtitleController.swift:41` declares `public let overridePolicy: SubtitleOverridePolicy?`, `:43` takes it, and `:50`/`:57`
feed it into the content ID. `SubtitleSidecarSession.swift` constructs the controller in three places - `:23` (property
initialiser), `:49` (invalidation) and `:164`, which is inside `close()` at `:161-165`, not a reload - and all three are bare.
The lab's correction is recorded here: the third site is a close.

| what | value |
| --- | --- |
| the property | `SubtitleController.swift:41` |
| the initialiser | `:43` `public init(overridePolicy: SubtitleOverridePolicy? = nil)` |
| feeds into the content ID | `:50`, `:57` |
| construction sites | `SubtitleSidecarSession.swift:23`, `:49`, `:164` (inside `close()`, `:161-165`) |
| sites passing an argument | 0 |
| `overridePolicy` in the session | 0 |

The scan scope, named: the three construction sites are every `SubtitleController(` occurrence in the 146-file module
snapshot at `4b651d8d` (desk scan of that snapshot, shipped as `files/slices/scan.tsv`); nothing outside it was searched.

## What the change must do

1. The session carries the policy it was built with and passes it at all three sites, so the controller a close leaves behind
   agrees with the one the session started with.
2. The policy enters through the session's own construction with a `nil` default, so every existing caller compiles unchanged
   and the content ID is unchanged when nothing is set.
3. The three sites stay the only construction sites.

## What it must not break

The content-ID inputs at `SubtitleController.swift:50` and `:57`, the plan text at `SubtitlePlan.swift:197`
(`feedOptText(overridePolicy?.rawValue)`), and the tests that set the policy directly.

Acceptance is measurable in three parts: the three sites pass the same value (one grep, three hits with an argument); a session
built without a policy produces byte-identical content IDs to today's; and `close()` leaves a controller whose policy equals
the session's.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
