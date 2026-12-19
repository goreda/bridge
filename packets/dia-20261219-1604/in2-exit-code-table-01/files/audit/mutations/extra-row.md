# Exit codes

Every place this tree leaves a process exit code, and what the code means. Written 2026-12-19 after two
sides measured two different sets on the same tree (the architect read {0,1,2,70,75,125}, ops read
{125,70,71}) and neither was complete: both scans looked for `_exit(<digits>)`, and the quit watchdog
writes its code inside a ternary, `Darwin._exit(claimedPhase == 3 ? 71 : 70)`, where a literal scan
cannot see it. That was the fourth measurement that day which contradicted the code because it looked at
a pattern instead of the code.

## No line numbers in this table

A row is **file, symbol, code, meaning**. Not a line number.

The audit resolves each row's symbol to the lines it currently occupies and prints them; a line number
written here would be stale the next time a patch moved a line. It was stale within the same day: the
first version of this table carried line numbers, the camera heartbeat patch moved the lines below it,
and rows that read `Camera/Runtime.swift:1137 exit(75)` pointed at `try sampler.run()` while the call sat
twenty lines further down. A reader checking the table by line number at that commit found nothing, and
the table was right about the code the whole time.

So the table names the symbol, and the audit does the finding. A patch that moves lines does not touch
this file. A patch that adds or removes an exit does: every exit call appears here, ternary included,
and a code hidden in a ternary is a code missing from this table until it is written down. When a new
exit is added, this file changes in the same commit.

## Direct exit sites

| file | symbol | code | meaning |
|---|---|---|---|
| `UI/PanelFramesDump.swift` | `runIfRequested` | 0 | the inert panel-frame dump finished |
| `App/main.swift` | top-level, `--bootcheck` | 0 | no-UI boot check passed (auto-update stager) |
| `Camera/Runtime.swift` | `apply` | 0 | the camera helper child stopped the session for the parent's command, or found it already not running |
| `Camera/Runtime.swift` | `stopSessionLocked` | 0 | the child finished a stop and left |
| `Camera/Runtime.swift` | `cli` | 0 | the parent closed the command pipe |
| `Camera/Runtime.swift` | `sampleHungVision` | 75 | the camera helper gave up on its parent's command channel |
| `Camera/Runtime.swift` | `releaseForSilentParent` | 76 | the camera helper child released the camera and left because the parent's main thread stopped beating for 30 s (`CameraHelperEngine.silentParentSeconds`): a blocked main thread cannot beat, and the device must not stay held |
| `Playback/Gates.swift` | `finish` | 0 / 1 / 3 | gate run passed with no partials / failed / finished with partial results and no failure, from `failed ? 1 : (partials > 0 ? 3 : 0)` |
| `Playback/Gates.swift` | `verdictExit` | 0 / 1 / 3 | the same three, from the same ternary at a second call site |
| `Playback/Gates.swift` | `run` | 2 | explicit existing local media required and absent |
| `UI/PanelFramesDump.swift` | `noSuchSymbol` | 0 | a row for a symbol that has no call site |
| `ThreeD/Prepare.swift` | `watchOwner` | 125 | a helper child found its owner gone and left without running its own cleanup |
| `App/AppDelegate.swift` | `armLaunchWatchdog` | 72 | launch watchdog fired: `didFinishLaunching` did not return within `launchWatchdogSeconds` (20 s, a policy number, not a measurement), owned children released first |
| `App/AppDelegate.swift` | `applicationDidFinishLaunching` | 1 | staged run paths could not be prepared |
| `App/AppDelegate-Menu.swift` | `QuitToken.armQuitWatchdog` | 70 / 71 | quit watchdog fired before cleanup finished (`reason=cleanup-incomplete`) / after cleanup and still hung (`reason=post-cleanup-hang`), from `claimedPhase == 3 ? 71 : 70` |
| `Export/UI.swift` | `runIfRequested` | whatever `run()` returns | `olculmedi` |

71 and 70 are each produced by two lines inside `armQuitWatchdog`, not one: the value written into
`quit-debug.log` and the value the process actually exits with. A table that lists one of them is wrong
about the other.

`Playback/Gates.swift` has two call sites for the same ternary (`finish` and `verdictExit`) because one
writes the run's verdict and the other is the exit that follows it; both are listed, since a reader
grepping for the code finds two.

## Codes that arrive through a variable, not a literal

`App/main.swift` hands the exit code to `exit(code)` from five CLI entry points at top level, so this
table cannot be a literal scan and has to list the helpers too:

| entry point (`App/main.swift`, top level) | symbol that returns the code | codes it can return |
|---|---|---|
| `PrepareWorker.cli` | `ThreeD/Prepare.swift` `cli` and `watchOwner` | 0, 2, 3, 4, 64, 75, 125 (64 a bad job, 2 errors, 75 cache busy, 125 the owner is gone) |
| `KitCompiledCache.probeCLI` | its own `probeCLI` | not enumerated here, so `olculmedi` |
| `CameraVisionWorkerCLI.cli` | `Camera/Runtime.swift` `cli` and the packet paths it serves | 0, 4, 5, 75 |
| `CameraHelperCLI.cli` | the same camera runtime file | `olculmedi` for the full set |
| `ThreeDSelfTestCLI.run()` | `ThreeDSelfTestCLI.run` | `olculmedi` |
| `Export/UI.swift` `runIfRequested` | `run()` | `olculmedi` |

Those codes arrive through `return`, not through an `exit(` call, so the symbol audit finds the call site
and not the numbers: a row here is read by reading the symbol. A code missing from this table is a code
nobody can read. The moment a helper returns a number that is not here, "exit 4" in a forensics log means
nothing.

## Why 72 and not 71

The forensics report's own note (`Core/Diag.swift`, `RunForensics.report`) reads "our own quit watchdog
(_exit 70/71) versus an external SIGKILL" and cannot tell a launch-time exit from a quit-time one. The
launch watchdog therefore takes 72: a launch hang and a quit hang must not share a number, or the exit
code stops answering the first question anyone asks. Forensics reads the line, not the number: the
watchdog prints exactly one greppable line before it exits, `[GOR] launch watchdog: didFinishLaunching
did not return within 20000 ms, exiting 72`, built from `launchWatchdogSeconds` so the number in the line
cannot drift from the number in the policy.

## The rule this table exists for

A code is usable only after it appears here. The commit that introduces an exit code adds its row, with
the file, the symbol and what the code means; a code that is not in this table has no agreed meaning, so
two readers will disagree about it and forensics will read the wrong one. That is what happened to 71:
the quit watchdog already wrote it inside a ternary, the launch watchdog took it, and a launch-time exit
would have been read as a quit-time one.

A number that arrives with a patch but without a row is not a reserved number. It is an unclaimed one,
and the next patch will take it.
