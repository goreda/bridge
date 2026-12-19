// VolumePolicy seam (lane lane/volume-policy-2026-11-19, base gorav main
// c14319061ef70a0a65caed32c78b8c84bb46922e).
//
// Pure value-type policy resolving requested volume and boost against
// gor's real ceiling model, with typed refusal for non-finite input. No
// mpv, no host, no AVFoundation calls: effects are DATA mirroring gor's
// exact commands, so the later host wiring is a one-line call that
// replaces the embedded host's clamp-to-100 without losing gor behaviour.
//
// Mirrored host source (goreda/instinct, branch mac-source-sync-20261103
// @ 4d8ba0c63a1d3d3a7f3e3b90832e088bc479a0a2, tree under archive/gor):
//   Sources/gor/gor/PPController.swift:68        defaultVolume = 1.0
//   Sources/gor/gor/PPController.swift:3864-3867 setVolume clamps [0,1],
//                                                sends Int(volume*100)
//   Sources/gor/GorUI/MenuActions.swift:470-471  menuVolUp/Down: add +/-5
//                                                (mpv clamps at volume-max)
//   Sources/gor/GorUI/MenuActions.swift:539-541  menuVolMax = setVolume(
//                                                defaultVolume) == 100
//   Sources/gor/GorUI/MenuActions.swift:1925-1940 boost verbs: up =
//                                                volume-max 200 then add
//                                                +10; down = add -10;
//                                                off = volume 100,
//                                                volume-max 130
//   Sources/gor/AppDelegate.swift:1437           launch --volume=100
//
// Ceiling model: the plain set path clamps at 100 (gor's own clamp in
// PPController.setVolume, preserved); the add path clamps at volume-max,
// which is mpv's default 130 until boost raises it to 200; boost off
// restores volume 100 and volume-max 130. Clamps are gor's behaviour and
// are preserved; refusals are only for non-finite input, which gor never
// sees because its UI can't produce one - the typed seam must.
