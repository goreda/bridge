# implement-windowed-restore-clamps-to-the-visible-frame

Project: gor. Kind: change.

Base: gor 1fc31c611e

The ask, from the owner's containment report (the UI escaping to the screen height, and the section seen on the way back
from fullscreen). The restore path hands the saved frame straight to AppKit:

- `:90-92` `private func applyRestore(_ f: WindowFrame)` calls `window.setFrame(NSRect(x: f.x, y: f.y, width: f.width, height: f.height), display: true, animate: false)`.
- Three callers reach it: the external fullscreen-exit observer (`:80`), the transition's `.exitFullscreen(let restore)` (`:121`), and the PiP exit (`:164`).
- Nothing between the saved frame and `setFrame` reads a screen: the file's only screen read is the PiP origin at `:148-150`.

So a frame saved while the window sat on a larger display, or saved before a display changed, comes back verbatim: taller or
wider than the visible frame, or with its origin off-screen. The window then overflows the screen on every path that
restores it, and the user sees the UI escape the screen height.

Pre-check, as each cut carries one: the property is not in the base. The carried bytes have no clamp anywhere - `applyRestore`
is three lines and reads no screen - and the file declares no pure function that could be measured without AppKit.

## What the change must do

1. A saved frame that does not fit the visible frame is restored inside it: the size shrinks only as far as the visible
   frame requires, and the origin is pulled inside so the whole frame stays on screen.
2. A saved frame that already fits the visible frame comes back unchanged, byte for byte in its four values.
3. The rule is a pure function the witness can compile without AppKit, so the geometry is measured, not asserted; every
   restore path above goes through it.

## What it must not break

The `setFrame` call keeps its shape (`display: true`, `animate: false`), the PiP origin rule at `:148-150`, the state
machine and the notification reconcile stay as they are.

## The package

`files/slices/WindowModeController.swift` is the file the tree carries, byte-identical to it (168 lines, sha256 in
`files/pins.tsv`). `files/candidate/WindowModeController.swift` is the desk's reference candidate: the same file with
`clampedRestore(_:visible:)` declared outside the AppKit guard and `applyRestore` reading the screen's visible frame and
applying the clamp. It is not the lab's patch; it exists so the checks are known passable and so the arms derive from a
file that passes. `files/witness/main.swift` with `files/witness/WindowFrame.swift` compiles the candidate's clamp against
a stub frame and prints two named witnesses; `files/witness/base/main.swift` prints the base's answers, red by
construction because the carried file has no clamp. `files/check.py` measures the three text properties (the clamp is
outside the guard, the restore path applies it, the `setFrame` shape is unchanged). `files/fixture/arm1` removes the clamp,
`arm2` makes a restore take the whole visible frame even when the saved frame fits, `arm3` keeps the clamp and leaves the restore path unchanged. `files/arms.tsv`
names the check each arm breaks, and `run.sh` requires each arm to break that one and nothing else.

## What the lab owes

A patch applicable to `1fc31c611e` - a patch that lands where these line numbers have moved rebases them and says so - a
candidate of its own, the three negative arms in the shape this package uses, and one LEDGER row.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone - the candidate passes all four added checks (two compiled witnesses and two source checks) and its one preservation check, the carried base fails all four added checks and no preservation check, and each arm shows its own diagnosis and nothing else; the lab's patch lands on `1fc31c611e` with its LEDGER row.
