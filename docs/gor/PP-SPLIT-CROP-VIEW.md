# pp-split-crop-view: the PPController rebuild cannot see the Crop sibling

## What the view is

`Tests/Structure/pp_split.py` rebuilds the former `PPController.swift` byte-exactly from the parts
listed in `Tests/Structure/pp-split-manifest.json` (ten parts) and refuses a rebuild whose sha256
differs from the stored one.

## What it cannot see

`Controller/PPController-Crop.swift` is not one of the ten parts. Anything that moved into that
sibling is invisible through the rebuild.

## Evidence: two cells tripped on it independently

| cell | assertion | what it saw | where the code actually is |
| --- | --- | --- | --- |
| FontDropGuard | `test_fontguard.py:47` `assert 'pathExtension' not in s` | `s` is the whole resolved carrier, which holds two audio-open `pathExtension` uses | the guard's own section, `PPController-Crop.swift:2988-3028`, uses `path.lastIndex(of: ".")` at 3023 and has no `pathExtension` |
| PanelFocus | `test_panel_key_ownership.py:240-242` counts `PanelKeyOwnership.shared.mayKeyPlayerWindow()` in the rebuild | 0 | `PPController-Crop.swift:1118` `guard PanelKeyOwnership.shared.mayKeyPlayerWindow() else { return }`, inside `claimFocusForClick()` at 1113 |

Both cells read a text that no longer carries what they assert. The code is in the sibling, and the
move that put it there is `8e87fb43` (2026-12-06, "Merge W4 (goreda/wireframe-w4-face-mesh e39df165)
onto the delivery branch: station layout ..."), which also deleted `Player/FontDropGuard.swift` and
folded its content into the same file as the `// MARK: - FontDropGuard.swift` section.

## Decision (2026-12-21)

The part list does not gain Crop. The rebuild's whole value is that it reproduces the old file
byte-for-byte against a stored sha256; a sibling part would destroy exactly that identity.

## Where to read instead

Read the carrier that holds the unit: `Controller/PPController-Crop.swift` directly, or
`section_source.section_text_exact` for a folded unit. Never read the `pp_split` view for code that
moved.

## How to tell whether the token you assert lives in a moved section

1. Resolve by content, not path. The `gor_src` fallback (unique basename, then MARK section, then
   principal type) already names the carrier. If the carrier's file name is not the unit's name, the
   unit was folded and the file is shared.
2. Slice before scanning. Take the unit's MARK section and count the token in the slice and in the
   whole file. Equal counts mean the token is the unit's; a larger whole-file count means the scan is
   reading someone else's code.
3. Check `pp-split-manifest.json` before reading through `pp_split`. If a sibling declares the same
   origin MARK (`// MARK: - PPController.swift`), the rebuild excludes it.
4. Blame the deciding line. A line whose blame lands on `8e87fb43` moved with the station layout;
   assert where it lives now.
5. A token that "went missing" usually moved. Grep the station directory (`Sources/gor/<Station>/`)
   for it before calling it behaviour loss.
