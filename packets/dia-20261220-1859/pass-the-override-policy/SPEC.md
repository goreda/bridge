# pass-the-override-policy

Project: gor. Kind: change.

The ask: make the product pass the subtitle override policy it can already accept. `SubtitleController.swift:41` declares
`public let overridePolicy: SubtitleOverridePolicy?`, `:43` takes it in the initialiser, and the value is fed into the content
ID twice, at `:50` and `:57`. `SubtitleSidecarSession.swift` constructs the controller in exactly three places - `:23`
(property initialiser), `:49` (invalidation) and `:164` (reload) - and all three call `SubtitleController()` with no argument,
so the policy is nil everywhere the product builds one.

| what | value |
| --- | --- |
| the property | `SubtitleController.swift:41` |
| the initialiser | `SubtitleController.swift:43` `public init(overridePolicy: SubtitleOverridePolicy? = nil)` |
| feeds into the content ID | `:50`, `:57` |
| product construction sites | `SubtitleSidecarSession.swift:23`, `:49`, `:164` |
| of those, sites passing an argument | 0 |
| `overridePolicy` anywhere in `SubtitleSidecarSession.swift` | 0 |

## What the change must do

1. `SubtitleSidecarSession` carries the policy it was built with and passes it at all three sites, so the three controllers a
   session can hold agree on it.
2. The policy comes in through the session's own construction, defaulting to `nil`, so every existing caller compiles
   unchanged and the content ID is unchanged when nothing is set.
3. The three sites stay the only construction sites: the reload at `:164` must not build a controller with a different policy
   than `:23` did.

## What it must not break

The content-ID inputs at `SubtitleController.swift:50` and `:57`, the plan text at `SubtitlePlan.swift:197`
(`feedOptText(overridePolicy?.rawValue)`), and the tests that set the policy directly
(`subtitle-tests/SubtitlePlanTests.swift`). No new default value: `nil` stays `nil`.

The scope is desk-read: both files ship whole at `4b651d8d` with their whole-file sha256 in `files/pins.tsv`. The desk check
proves the gap exists at the pin; the build and the tests are the lab's. Reverse arms in `files/arms.tsv`: `arm1` passes an
argument at one site, `arm2` gives the session its own policy property.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
