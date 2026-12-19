# 1ns-2502e: does the zoom change the picture's height, or only the fov inside vr180_look?

Cut 2026-12-20 02:25 (+03). For: 1ns. Class: product card (real product slice; the change under review is a real
diff, not a fixture the desk wrote). Accountable: the player lane lead (relayed by main).
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

## What this card is

A review of LAB 2502e, a five-file change on delivery base `778901834e5b0a70cf1811d122128e464d9d1536` (+79/-10).
The previous round rejected 2502c 4/4 NO, and the root cause is different this time: **the zoom does not grow the
film rectangle. It happens as an fov inside `vr180_look`** - one `set_property` on `user-data/vr180-look/fov` - and the
window's ui height is then derived from that fov through `vrFovScale` and clamped against a ceiling. This card asks the
owner's own five questions about that behaviour, in the order the spec asks them.

## Pins

Each row is the line's own text, read off the delivery tree by the lane at the base above. `files/pins.tsv` is the
same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `p1` | `vr180-look.lua:1439` | `mp.set_property("user-data/vr180-look/fov", string.format("%.4f", manual_fov))` | target (block 1436-1440) |
| `p2` | `vr180-look.lua:1454` | `publish_manual_fov()` | caller (script message 1441-1461, after nudge 1453) |
| `p3` | `vr180-look.lua:1516` | `publish_manual_fov()` | caller (periodic timer 1498-1518, after eased hold 1515) |
| `p4` | `PPController.swift:447` | `var vrManualFov: Double = 0` | target (field, class 31) |
| `p5` | `PPController.swift:1568` | `"observe_property", 9196905, "user-data/vr180-look/fov"` | target (onConnected 1556, init 1534) |
| `p6` | `PPController.swift:1681` | `if obj["name"] as? String == "user-data/vr180-look/fov" {` | target (onLine 1681-1684) |
| `p7` | `PPController+Geometry.swift:654` | `func noteManualFov(_ data: Any?) {` | target (extension 60, called from 1683) |
| `p8` | `Style.swift:169` | `static func vrFovScale(manualFov: Double) -> CGFloat {` | target (enum 58, called from Crop 1358) |
| `p9` | `PPController-Crop.swift:1348` | `let ceilingRect = isFullscreen ? screenFrame : visibleFrame` | target (block 1346-1353) |
| `p10` | `PPController-Crop.swift:1354` | `let fovScale` | target (block 1354-1371, zoomH at 1364) |
| `p11` | `PPController-Crop.swift:1379` | `let cap = max(0, ceilingRect.height - win.frame.height)` | target (growth block 1376-1382) |
| `p12` | `PPController-Crop.swift:1392` | `if spineChromeBounds.maxY > bounds.maxY {` | target (block 1390-1394) |
| `p13` | `PPController-Crop.swift:1398` | `GeomTrace.logChanged("zoomRail"` | measurement (block 1395-1404, [3D-ZOOM-RAIL]) |

The five files are named as the lane named them: bare names, no directory. `files/check_pins.py` reads the table
in structural mode here (no tree, so `anchors_checked=0`), and with a tree it resolves a bare name at the tree
root, under `archive/gor` and under `archive/gor/Resources/vendor`; your line numbers are what the table is
for, so a row that misses its anchor is reported with your line number.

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
