# 1ns-2502e: does the zoom change the picture's height, or only the fov inside vr180_look?

Cut 2026-12-20 02:34 (+03). For: 1ns. Class: product card (real product slice; the change under review is a real
diff, not a fixture the desk wrote). Accountable: the player lane lead (relayed by main).
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

## What this card is

A review of LAB 2502e, a five-file change on delivery base `778901834e5b0a70cf1811d122128e464d9d1536` (+79/-10).
The previous round rejected 2502c 4/4 NO, and the root cause is different this time: **the zoom does not grow the
film rectangle. It happens as an fov inside `vr180_look`** - one `set_property` on `user-data/vr180-look/fov` - and the
window's ui height is then derived from that fov through `vrFovScale` and clamped against a ceiling. This card asks the
owner's own five questions about that behaviour, in the order the spec asks them.

## Pins

Each row is the line's own text, read off the delivered tree at `778901834e5b0a70cf1811d122128e464d9d1536` by
ops, who found all 13. `files/pins.tsv` is the same table in machine form: pin, file, line, anchor, role, note.

**p129 superseded.** Its pins came from the lane's working copy, and seven rows missed the delivered tree by
two to four lines; `p9` also carried a different line: in the delivered tree the windowed ceiling is the
window's own screen's `visibleFrame`, not `visibleFrame` alone. This table was read off the delivered tree
`778901834e5b0a70cf1811d122128e464d9d1536`. The card id is the same, so a receipt must name the table it was
measured against: this one.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `p1` | `vr180-look.lua:1439` | `mp.set_property("user-data/vr180-look/fov", string.format("%.4f", manual_fov))` | target |
| `p2` | `vr180-look.lua:1454` | `publish_manual_fov()` | caller |
| `p3` | `vr180-look.lua:1516` | `publish_manual_fov()` | caller |
| `p4` | `PPController.swift:449` | `var vrManualFov: Double = 0` | target |
| `p5` | `PPController.swift:1568` | `self.persistentConnection.write(#"{"command":["observe_property",9196905,"user-data/vr180-look/fov"]}"#)` | target |
| `p6` | `PPController.swift:1681` | `if obj["name"] as? String == "user-data/vr180-look/fov" {` | target |
| `p7` | `PPController+Geometry.swift:657` | `func noteManualFov(_ data: Any?) {` | target |
| `p8` | `Style.swift:172` | `static func vrFovScale(manualFov: Double) -> CGFloat {` | target |
| `p9` | `PPController-Crop.swift:1352` | `let ceilingRect = isFullscreen ? screenFrame : ((window?.screen ?? NSScreen.main)?.visibleFrame ?? screenFrame)` | target |
| `p10` | `PPController-Crop.swift:1358` | `let fovScale = PhotonFont.vrFovScale(manualFov: vrManualFov)` | target |
| `p11` | `PPController-Crop.swift:1379` | `let cap = max(0, ceilingRect.height - win.frame.height)` | target |
| `p12` | `PPController-Crop.swift:1392` | `if spineChromeBounds.maxY > bounds.maxY { spineChromeBounds.size.height = max(0, bounds.maxY - spineChromeBounds.minY) }` | target |
| `p13` | `PPController-Crop.swift:1397` | `        GeomTrace.logChanged("zoomRail", String(format: "[3D-ZOOM-RAIL] fullscreen=%d picture=%.1f,%.1f,%.1fx%.1f ceiling=%.1fx%.1f window=%.1f,%.1f,%.1fx%.1f rail=%.1f,%.1f,%.1fx%.1f uiClip=%.1f layoutScale=%.6f",` | measurement |

The five files are named as the lane named them: bare names, no directory. `files/check_pins.py` reads the table
in structural mode here (no tree, so `anchors_checked=0`), and with a tree it resolves a bare name at the tree
root, under `archive/gor` and under `archive/gor/Resources/vendor`; your line numbers are what the table is
for, so a row that misses its anchor is reported with your line number.

The anchors are the lines' whole text, not a token form of them and not elided: `p5` is the `write(#"..."#)`
call with its commas and its raw-string quotes, `p12` is two statements on one line because that is how the
line stands, and `p13` is the whole format string, 214 characters with the line's indent, ending in a comma
because the call's remaining arguments sit on 1398-1403. A row that does not land on its anchor in your tree
is a pin error: report it with your line number.

The lane's two caveats, recorded rather than worked around: **COMPILE NOT RUN** (no swiftc on the lane's host), and
the diff carries **no `script-message-to vr180_look`** - the single `set_property` at `p1` is the only publication.

## The five questions, in the owner's order

1. As zoom increases, does the ui height increase?
2. Is the ceiling the screen: `visibleFrame` in windowed mode, `screen.frame` in fullscreen?
3. On rotate, does the height return to its pre-zoom value?
4. Has the ratchet come back: does the hold take only a snapshot, and not feed the growth?
5. Has the number of messages or properties sent to `vr180_look` changed? It must be zero.

## What the receipt must show

- For each of the five questions: the answer, the line it rests on from the table above, and the numbers behind it.
  Question 5 is answered by counting the outbound messages and properties on the lua side, not by reading the diff.
- The `[3D-ZOOM-RAIL]` line from `p13`, printed for a windowed run and a fullscreen run, with `ceiling`, `rail`,
  `uiClip` and `layoutScale` as they appear.
- A zoom-in and zoom-out sequence in one session, so question 3's return is shown rather than inferred, and a rotate
  between them.
- The base revision you read, and whether the five files matched the line numbers in this table. A row that does not
  land on its anchor is a pin error, reported with your line number.

## Accept

Acceptance (fixed, verbatim): labin kendi sentetik kolu + kartla gelen redakte taban paketi; urun davranisi
NOT_RUN. What ships with this card is `files/pins.tsv` (the 13 rows), `files/check_pins.py` and `run.sh`; no
product file and no product bytes travel with it.

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The five answers are each backed by a printed number or line, not by a reading of the diff.
- The compile status is stated: the lane could not compile; if you cannot either, say so and say what that leaves
  unverified.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product file,
log or private path. A decline for scope is not a return.
