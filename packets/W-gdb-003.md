# W-gdb-003 WindowModePlan edge tests
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-003

```packet-json
[product source removed 2026-12-25: 33 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
window-mode transitions (windowed/fullscreen variants) are planned by WindowModeState.transition (GorAVPlaybackCore, Linux-testable) and only applied to AppKit by WindowModeController; edge inputs - toggle storms, display disconnect mid-fullscreen, zero-size/minimized source, multi-screen move, stale plan applied after abort - have no fixture coverage, so a bad plan ships as a lost or flickering window.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav).
- real source: Sources/GorAVPlaybackCore/WindowModePlan.swift (sha256 cce8e9b8, 163 lines) - WindowModeState.transition, the planner; Sources/window-mode-tests/main.swift (sha256 09640617, 6136B) - the existing suite to extend.
- real test command: swift run window-mode-tests (macOS target; Linux runs the portable model below).

## expected behaviour
an edge-case suite over a deterministic synthetic display model: the five input classes above, asserting exact plan sequences and terminal states; no real window server. the suite is portable so it runs on Linux against the plan logic, with the macOS leg riding the existing executable.

## exact call site and interface
WindowModeState.transition (pinned excerpt) and the window-mode-tests executable entry point; fixtures + expected tables + runner are the deliverable.

## pinned ABI decisions (integrator, 2026-11-15)
the plan/state API lives in Sources/GorAVPlaybackCore/WindowModePlan.swift (same pin; platform-free, Linux-tested by window-mode-tests W1-W21) - NOT in the Darwin-only controller excerpt above, which only APPLIES decisions to AppKit:
- public struct WindowFrame { x, y, width, height: Double }
- public enum WindowMode: String, CaseIterable { windowed, fullscreen, pictureInPicture }
- public enum WindowModeRefusal: Error { alreadyInMode(WindowMode), requiresWindowedFirst(from: WindowMode, to: WindowMode), noRestoreFrame, degenerateContentSize }
- public enum WindowModeDecision { enterFullscreen(saveRestore: WindowFrame), exitFullscreen(restore: WindowFrame?), enterPiP(pipFrameSize: PipSize, saveRestore: WindowFrame), exitPiP(restore: WindowFrame?) }
- public struct PipSize { width, height: Double; static defaultMaxWidth = 480.0; static defaultMaxHeight = 270.0; static fit(contentWidth:contentHeight:maxWidth:maxHeight:) -> Result<PipSize, WindowModeRefusal> } - aspect-preserving fit, .degenerateContentSize refusal, never a guessed size
- public struct WindowModeState { mode: WindowMode; windowedRestore: WindowFrame?; mutating transition(to: WindowMode, currentWindowedFrame: WindowFrame?, contentSize: (width: Double, height: Double)? = nil) -> Result<WindowModeDecision, WindowModeRefusal> } - state advances only on success; a refusal leaves it untouched
- direct fullscreen<->pictureInPicture hops are REFUSED (.requiresWindowedFirst): the edge atlas asserts this refusal, never expects a hop.

## behaviour that must not change
the planner's current accepted behavior on non-edge inputs; Package.swift target graph; no new dependency.

## acceptance test (from the product repo)
swift run window-mode-tests stays green AND the new edge fixtures pass; a seeded wrong plan (negative control) fails the suite.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVPlaybackCore/WindowModePlan.swift (sha256 cce8e9b8, lines 104-161 of 163)
```swift id=source1
[product source removed 2026-12-25: 56 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"class":"toggle-storm","ops":["fullscreen","fullscreen","windowed"],"expectTerminal":"windowed","expectRefusals":["alreadyInMode(fullscreen)"]},
 {"class":"fs-pip-hop","ops":["fullscreen","pictureInPicture"],"expectRefusals":["requiresWindowedFirst(from:fullscreen,to:pictureInPicture)"]},
 {"class":"zero-size-pip","ops":["pictureInPicture"],"contentSize":[0,400],"expectRefusals":["degenerateContentSize"]}]
```
