// AudioTrackControl seam (lane lane/audio-track-control-2026-11-19, base
// gorav main c14319061ef70a0a65caed32c78b8c84bb46922e).
//
// Pure value-type seam for the audio-track control surface NOT already
// covered by the product AudioTrackPlan (Sources/GorAVPlaybackCore/
// AudioTrackPlan.swift, merged at debb495c: auto/index/language selection,
// ordered language preferences, duplicate-index refusal, AudioDelay value
// type with the +/-600s limit). This seam adds, from gor's real code:
//   - aid cycling with wrap (cycle audio / cycle audio down),
//   - direct selection with the menu's path fence and id -1 -> "no",
//   - delay adjustment plans (+/-0.1 steps, reset to 0) with the
//     confirm-before-commit readback contract.
// No mpv, no host, no AVFoundation calls: effects are data. Validation
// completes before any plan exists; a refused request yields no plan.
//
// Mirrored host source (goreda/instinct, branch mac-source-sync-20261103
// @ 4d8ba0c63a1d3d3a7f3e3b90832e088bc479a0a2, tree under archive/gor):
//   Sources/gor/GorUI/MenuActions.swift:473-474   cycle audio / down
//   Sources/gor/GorUI/MenuActions.swift:1552      track property: audio->aid
//   Sources/gor/GorUI/MenuActions.swift:1589-1607 menuSelectTrack: live path
//                                                 must equal the snapshot
//                                                 path, id must exist,
//                                                 id -1 selects "no"
//   Sources/gor/GorUI/MenuActions.swift:475-477   audio delay +/-0.1 / reset
//   Sources/gor/AppDelegate.swift:3284-3287       the delay menu items
//   Sources/gor/gor/PPController.swift:3400-3427  reset -> set_property 0,
//                                                 else add; get_property
//                                                 readback; OSD only on a
//                                                 confirmed finite reply;
//                                                 failure commits nothing
//   Sources/gor/gor/PPController.swift:3435-3466  embedded path: target =
//                                                 reset ? 0 : current+delta,
//                                                 state only after acceptance


/// What aid points at. `.no` mirrors menuSelectTrack's id -1 -> "no".
