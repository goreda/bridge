// GORAV-AUDIO-FILTERS route-plan seam (lane lane/audio-filter-route-2026-11-19,
// base gorav main c14319061ef70a0a65caed32c78b8c84bb46922e).
//
// Pure value-type planner for the audio filter route: takes the enabled
// stages (boost, channel mix, equalizer - the order of the existing host
// code sections) and returns a deterministic ordered plan with typed
// refusal for unsupported combinations and a bounded stage count. No mpv,
// no host, no AVFoundation calls: the descriptor is DATA mirroring the
// real host vocabulary so later host wiring is a one-line call.
//
// Mirrored host source (goreda/instinct, branch mac-source-sync-20261103
// @ 4d8ba0c63a1d3d3a7f3e3b90832e088bc479a0a2, tree under archive/gor):
//   Sources/gor/GorUI/MenuActions.swift:1909   AudioMenuState.channelLayout
//                                              default "auto-safe"
//   Sources/gor/GorUI/MenuActions.swift:1917-1921 audioEqualizerPresets
//                                              (bass boost / voice / treble
//                                              lavfi equalizer curves)
//   Sources/gor/GorUI/MenuActions.swift:1925-1940 menuVolBoostUp/Down/Off
//                                              (volume-max 200, add +/-10,
//                                              restore volume 100 max 130)
//   Sources/gor/GorUI/MenuActions.swift:1954-1957 menuAudioChannels
//                                              (set_property audio-channels)
//   Sources/gor/GorUI/MenuActions.swift:1974-1981 menuAudioEqualizer
//                                              (af remove/add @goreq as a
//                                              unit: presets never stack)
//   Sources/gor/AppDelegate.swift:3271-3275    channel layout menu values
//                                              (auto-safe/stereo/mono/5.1/7.1)
// The gorav embedded host has NO af route (GorAVPlayerHost.swift
// handleChromeCommand, :365-, has volume/mute cases only) - the gap this
// seam feeds.
//
// Atomicity: validation runs in full before a plan is produced; a refused
// request yields no plan at all. No partial routes.


/// Canonical stage order is declaration order: boost, channel mix,
/// equalizer (the order of the existing host code sections).
