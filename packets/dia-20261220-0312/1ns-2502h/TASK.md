# 1ns-2502h: does the zoom change the picture's height, or only the fov inside vr180_look?

Cut 2026-12-20 03:12 (+03). For: 1ns. Class: product card (real product slice; the change under review is a real
diff, not a fixture the desk wrote). Accountable: the player lane lead (relayed by main).
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

## What this card is

A review of the tip `09f05a47c00d5d22d73aa25c9a204fa3f79a9e42`, which is 2502d (`957a30400`) plus the fov
delivery, the screen ceiling and the window growth. 2502e and 2502f are not in this tree, so the card that
carried them, 1ns-2502e, is withdrawn; its pins were read at a tree this delivery no longer carries.

The previous round rejected 2502c 4/4 NO, and the root cause is different this time: **the zoom does not grow
the film rectangle. It happens as an fov inside `vr180_look`** - one publication of the property
`user-data/vr180-look/fov` (`p1`), reached from three call sites (`p2` at load, `p3` on the motion nudge, `p4` on
the held nudge) - and this tree adds a second channel, a direct `gor-vr-fov` script message (`p16`) received at
`p17`. The window's ui height is then derived from that fov through `vrFovScale` (`p9`, `p12`) and clamped
against a ceiling cut from the screen frame (`p10`, `p11`, `p13`).

## Pins

Each row is the line's whole text as it stands in `09f05a47c`, indentation included, with the caller the lane
gave. `files/pins.tsv` is the same table in machine form: pin, file, line, anchor, role, note. The role column
says what the line does for this card, and the table is 11 targets, 3 callers, 2 responses and 1 measurement.
Where the lane gave an anchor's indentation it is kept; `p2` is the one row it gave without it, and the desk
does not add whitespace it was not given.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `p1` | `vr180-look.lua:1441` | `    mp.set_property("user-data/vr180-look/fov", s)` | target |
| `p2` | `vr180-look.lua:1445` | `publish_manual_fov()` | caller |
| `p3` | `vr180-look.lua:1459` | `        publish_manual_fov()` | caller |
| `p4` | `vr180-look.lua:1521` | `    publish_manual_fov()` | caller |
| `p5` | `PPController.swift:449` | `    var vrManualFov: Double = 0` | target |
| `p6` | `PPController.swift:1568` | `            self.persistentConnection.write(#"{"command":["observe_property",9196905,"user-data/vr180-look/fov"]}"#)` | target |
| `p7` | `PPController.swift:1681` | `                    if obj["name"] as? String == "user-data/vr180-look/fov" {` | response |
| `p8` | `PPController+Geometry.swift:657` | `    func noteManualFov(_ data: Any?) {` | target |
| `p9` | `Style.swift:172` | `    static func vrFovScale(manualFov: Double) -> CGFloat {` | target |
| `p10` | `PPController-Crop.swift:1350` | `        let ceilingRect = isFullscreen ? screenFrame : ((window?.screen ?? NSScreen.main)?.visibleFrame ?? screenFrame)` | target |
| `p11` | `PPController-Crop.swift:1349` | `        let screenFrame = (window?.screen ?? NSScreen.main)?.frame ?? CGRect(origin: .zero, size: bounds.size)` | target |
| `p12` | `PPController-Crop.swift:1356` | `        let fovScale = PhotonFont.vrFovScale(manualFov: vrManualFov)` | target |
| `p13` | `PPController-Crop.swift:1370` | `            let cap = max(0, ceilingRect.height - win.frame.height)` | target |
| `p14` | `PPController-Crop.swift:1367` | `            let need = spineChromeBounds.maxY - bounds.maxY` | target |
| `p15` | `PPController-Crop.swift:1384` | `        GeomTrace.logChanged("zoomRail", String(format: "[3D-ZOOM-RAIL] fullscreen=%d picture=%.1f,%.1f,%.1fx%.1f railClip=%.1fx%.1f rail=%.1f,%.1f,%.1fx%.1f layoutScale=%.6f",` | measurement |
| `p16` | `vr180-look.lua:1442` | `    mp.commandv("script-message", "gor-vr-fov", s)` | target |
| `p17` | `PPController.swift:1698` | `                       (args[0] as? String) == "gor-vr-fov" {` | response |

The desk holds no compile statement for this tree, and does not invent one: the lane's COMPILE NOT RUN was
recorded against 2502e. If you cannot compile this tip either, say so and say what it leaves unverified.

## The five questions, in the owner's order

1. As zoom increases, does the ui height increase?
2. Is the ceiling the screen: `visibleFrame` in windowed mode, `screen.frame` in fullscreen?
3. On rotate, does the height return to its pre-zoom value?
4. Has the ratchet come back: does the hold take only a snapshot, and not feed the growth?
5. Has the number of messages or properties sent to `vr180_look` changed? It must be zero.

## What the receipt must show

- For each of the five questions: the answer, the line it rests on from the table above, and the numbers behind it.
- Question 5 counts both channels this tree has: the property `user-data/vr180-look/fov` (`p1`, `p6`, `p7`) and
  the `gor-vr-fov` client message (`p16`, `p17`). Say what each carries and show that the count of property
  publications did not change. Answer it by counting on the lua side, not by reading the diff.
- The `[3D-ZOOM-RAIL]` line from `p15`, printed for a windowed run and a fullscreen run, with `fullscreen`,
  `railClip`, `rail` and `layoutScale` as they appear.
- A zoom-in and zoom-out sequence in one session, so question 3's return is shown rather than inferred, and a
  rotate between them.
- The base revision you read, and whether the files matched the line numbers in this table. A row that does not
  land on its anchor is a pin error, reported with your line number.

## Accept

Acceptance (fixed, verbatim): labin kendi sentetik kolu + kartla gelen redakte taban paketi; urun davranisi
NOT_RUN. What ships with this card is `files/pins.tsv` (the 17 rows), `files/check_pins.py` and `run.sh`; no
product file and no product bytes travel with it.

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The five answers are each backed by a printed number or line, not by a reading of the diff.
- The compile status is stated for this tip.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
