# Exit codes

Every place this tree leaves a process exit code, with the line that produces it. Written 2026-12-19
after two sides measured two different sets on the same tree (the architect read {0,1,2,70,75,125},
ops read {125,70,71}) and neither was complete: both scans looked for `_exit(<digits>)`, and the quit
watchdog writes its code inside a ternary, `Darwin._exit(claimedPhase == 3 ? 71 : 70)`, where a literal
scan cannot see it. That was the fourth measurement that day which contradicted the code because it
looked at a pattern instead of the code.

The rule, so a third reader does not have to guess: every exit call appears here, ternary included, and
a code hidden in a ternary is a code missing from this table until it is written down. When a new exit
is added, this file changes in the same commit.

## Direct exit sites

| code | site | meaning |
|---|---|---|
| 0 | `UI/PanelFramesDump.swift:45` `exit(0)` | the inert panel-frame dump finished |
| 0 | `App/main.swift:14` `if ... "--bootcheck" { exit(0) }` | no-UI boot check passed (auto-update stager) |
| 0 | `Camera/Runtime.swift:1343`, `:1344`, `:1469`, `:1885` `exit(0)` | camera helper child finished, or its parent closed the pipe |
| 0 | `Playback/Gates.swift:238`, `:274` `exit(failed ? 1 : (partials > 0 ? 3 : 0))` | gate run passed with no partials |
| 1 | `Playback/Gates.swift:238`, `:274` (same calls, `failed`) | gate run failed |
| 1 | `App/AppDelegate.swift:517` `quitDebug("staged prepare failed"); exit(1)` | staged run paths could not be prepared |
| 2 | `Playback/Gates.swift:319` `exit(2)` | explicit existing local media required and absent |
| 3 | `Playback/Gates.swift:238`, `:274` (same calls, `partials > 0`) | gate run finished with partial results, no failure |
| 70 | `App/AppDelegate-Menu.swift:1038` `let exitCode = claimedPhase == 3 ? 71 : 70` and `:1049` `Darwin._exit(claimedPhase == 3 ? 71 : 70)` | quit watchdog fired before cleanup finished (`reason=cleanup-incomplete`) |
| 71 | the same two lines, `claimedPhase == 3` | quit watchdog fired after cleanup, still hung (`reason=post-cleanup-hang`) |
| 72 | `App/AppDelegate.swift:403` `_exit(72)` | launch watchdog fired: `didFinishLaunching` did not return within `launchWatchdogSeconds` (20 s, a policy number, not a measurement), owned children released first |
| 75 | `Camera/Runtime.swift:1137` `exit(75)` | camera helper gave up on its parent's command channel |
| 76 | `Camera/Runtime.swift:1226` `stopSessionLocked(generation: generation) { exit(76) }`, named by the line it prints at `:1221` | camera helper child released the camera and left because the parent's main thread stopped beating for 30 s (`CameraHelperEngine.silentParentSeconds`): a blocked main thread cannot beat, and the device must not stay held |
| 125 | `ThreeD/Prepare.swift:498` `guard getppid() == owner else { _exit(125) }` and `:501` | a helper child found its owner gone and left without running its own cleanup |

71 and 70 are each produced by two lines, not one: the value written into `quit-debug.log` and the
value the process actually exits with. A table that lists one of them is wrong about the other.

## Codes that arrive through a variable, not a literal

`App/main.swift:18-25` hands the exit code to `exit(code)` from five CLI entry points, so this table
cannot be a literal scan and has to list the helpers too:

| entry point | codes it can return (measured in its own file) |
|---|---|
| `PrepareWorker.cli` (`App/main.swift:18`) | 0, 2, 3, 4, 64, 75, 125 (`ThreeD/Prepare.swift:1205` 64 bad job, `:1207-1220` 2 errors, `:1213` 75 cache busy, `:1222` 4, `:2006` 3, `:498/501` 125) |
| `KitCompiledCache.probeCLI` (`App/main.swift:19`) | its own `probeCLI` return; not enumerated here, so `olculmedi` |
| `CameraVisionWorkerCLI.cli` (`App/main.swift:23`) | 0, 4, 5, 75 by the packet paths at `Camera/Runtime.swift:487-507`, `:1137` |
| `CameraHelperCLI.cli` (`App/main.swift:24`) | same camera runtime file; `olculmedi` for the full set |
| `ThreeDSelfTestCLI.run()` (`App/main.swift:25`) | `olculmedi` |
| `Export/UI.swift:1941` `exit(run())` | whatever `run()` returns; `olculmedi` |

A code missing from this table is a code nobody can read. `App/main.swift:18-25` takes the code from a
variable, so the table must list the helper exits as well as the literals; the moment a helper returns
a number that is not here, "exit 4" in a forensics log means nothing.

## Why 72 and not 71

`Core/Diag.swift:1526` reads "our own quit watchdog (_exit 70/71) versus an external SIGKILL" and cannot
tell a launch-time exit from a quit-time one. The launch watchdog therefore takes 72: a launch hang and a
quit hang must not share a number, or the exit code stops answering the first question anyone asks.
Forensics reads the line, not the number: the watchdog prints exactly one greppable line before it exits,
`[GOR] launch watchdog: didFinishLaunching did not return within 20000 ms, exiting 72`, built from
`launchWatchdogSeconds` so the number in the line cannot drift from the number in the policy.

## The rule this table exists for

A code is usable only after it appears here. The commit that introduces an exit code adds its row, with the
file, the line and what the code means; a code that is not in this table has no agreed meaning, so two readers
will disagree about it and forensics will read the wrong one. That is what happened to 71: the quit watchdog
already wrote it inside a ternary, the launch watchdog took it, and a launch-time exit would have been read as a
quit-time one.

A number that arrives with a patch but without a row is not a reserved number. It is an unclaimed one, and the
next patch will take it.
