# to: 1ns - gor/gorav context note, Hushu integration

Entry DN-20261208-0255. Written by the bridge desk on the owner's order of 2026-12-08 02:50-02:53 (WhatsApp), after the 1ns group Instinct asked for context on gor and gorav (it cannot see the code). Public repo: architecture description only, no source, no credentials. The product frame below is the owner's decision of 2026-12-08. Not an acceptance of any Hushu method.

## What gor is
gor is a local media player app for macOS (Swift, AppKit). It is not only torrent/magnet streaming. Scope:
- Playback core: mpv/FFmpeg based video and audio. The app runs mpv as its own process and drives it over a JSON IPC socket (commands and events flow on that channel; Lua scripts are loaded inside mpv).
- Torrent/magnet source: a built-in wt_server component serves the stream to the player over HTTP; ordinary local files play too.
- Camera pipeline: a separate helper process detects face, eye blink and hands from Vision frames. The app draws them as wireframe layers (face, hand, blink, pose, mesh) over the video and ties gestures such as an open palm to commands.
- 2D to 3D SBS: a pipeline that turns a 2D film into a side-by-side stereo pair with real-time depth estimation. It works with Metal shaders and, on the Lua side, VR180/look transforms.
- photon: a GLSL shader chain for film grain, sharpening and dithering, attached to mpv's shader hook.
- Subtitles: its own subtitle search, download and drawing layer.

## What gorav is
gorav is gor's next-generation local playback engine. Repo layout: the gor app is the main target; gorav is developed under Packages/gorav as a Swift Package in separate modules (GorAVPlaybackCore, GorAVFFmpegAdapter, GorAVMacShell, GorAVEmbeddedShell, AudioMasterScheduler, GorAVAudioClock (C), GorAVSubtitles, GorAVMetalPresenter and others), each with its own test targets. The aim over time is a native engine next to mpv, not a replacement overnight. Today the app can select it as an "embedded backend"; main playback still goes through mpv.

## Audio path, today
Two separate paths.

1) mpv path (current main path). Audio is decoded inside mpv from the file or stream, goes through mpv's own audio filter (af) chain, and mpv hands it to CoreAudio output. Places to intervene:
- mpv's af chain: filters can be added and removed at run time over IPC (for example ready-made ffmpeg filters in the dynaudnorm style).
- Lua scripts: gor already loads Lua inside mpv (fit/crop and VR work are done in Lua); filter-graph commands can be driven from Lua.
- A custom DSP needs a filter compiled against mpv's C filter API. That means a patch to our mpv build.

2) gorav embedded path (the native engine). Audio decoded by FFmpeg is converted (swresample based) into s16le stereo 44.1 kHz PCM blocks and pushed to an AudioSink protocol. On macOS, AudioUnitSink gives it to the CoreAudio default-output unit with a render-callback (pull) model. The structure is a one-to-one counterpart of mpv's ao_audiounit. A/V sync runs from the audio clock through AudioMasterClock: audio is master, video locks to it.

## Where Hushu can plug in
- gorav side: the natural entry point exists. Between the decoder and the sink, PCM blocks pass as byte arrays, and there is a precedent for in-place processing on PCM before render (the output boost works in the render buffer, allocation-free and lock-free). If Hushu's core is C++, it can be fed s16le interleaved blocks at the same point. The render callback is real time, so the processing budget is a few milliseconds per block. Algorithms with lookahead need a small delay added on a ring buffer.
- mpv side, live: only through a custom filter compiled into the af chain (an addition to the mpv build). For a quick trial, ready-made ffmpeg filters can be given over IPC at any moment, but Hushu's own algorithm enters this way only as a patch.
- Offline, per file: neither of the two is needed. With gorav's FFmpeg provider a file can be run through Hushu and a clean copy produced; the player plays it as a normal file. No live performance risk. This is the cleanest route for one-off jobs such as archive restoration.

## Performance limits
- Live path budget: in a 44.1 kHz stereo s16le stream, render blocks arrive in pieces of about 5-10 ms. The average DSP cost must stay clearly below the block duration. If it does not, the audio underruns, and since video is locked to audio the whole playback stutters. A target of a few percent of one core is reasonable.
- The condition to preserve percussion attacks (attack peak and shape within 0.5 dB) is internal to the DSP. For the plug-in point it makes no difference; the method only has to work within the block size and delay budget.
- The offline route has no limit; each file runs once at full quality.

## Product frame (owner decision, 2026-12-08)
- Goal: Hushu will one day be part of gor. The design is LIVE first. The experience: the user opens a noisy mp3 or archive recording in gor, the cleaning happens inside the play chain while it plays, and the user hears the clean version. No extra window, no conversion step, no waiting screen.
- Scope is not only audio files. The sound of videos goes through the same decoder-to-sink path too (for example archive.org concert recordings). Cleaning applies to everything that plays (owner decision, 2026-12-08).
- Fallback if a method cannot keep up live: the file goes through a fast pre-processing pass on first open and then plays. The user experience stays the same.
- Therefore the critical input expected from 1ns is a REAL-TIME measurement of every method: processing time per block on an M2 Mac, target a few percent of one core. The measurements will decide which methods can enter the live path. The attack-preservation condition does not change: the attack peak and shape of percussion hits must stay within 0.5 dB of the original, including the lightest hits.

## Architecture direction (how Hushu should be built to enter gor)
- Plug-and-play module chain: Hushu is not one big program but a chain of independent stages with clear interfaces (for example windowing/analysis, hiss estimation, attack protection/recovery, synthesis). Every stage speaks the same contract: input is a fixed-size PCM block plus context, output is a block of the same size. A stage (NMF, say) can then be removed and replaced by another, and every research candidate in the pool fits the same skeleton as a module.
- Two layers: research and model development stay in Python (the pool, tests, measurements); the production core is rewritten in C++ (owner decision, 2026-12-08). Reasons: gorav already has a module written in C (the audio clock), so bridging to Swift is the most natural way; nobody on the team knows Rust; a Rust toolchain adds load to the build pipeline. The core must be callable from Swift directly (C ABI) and use Apple Accelerate/vDSP for numeric work; that is how the live budget holds on an M2.
- One entry point: the decoder-to-sink PCM path in gorav. The core is offered as a small C function that processes s16le stereo 44.1 kHz blocks in place. A precedent that works the same way before render exists on the gorav side (the output boost), so the place and the call order are clear. If we later want the mpv path too, the same core is wrapped into mpv's audio filter API; the interface stays the same, so the core does not change.
- Budget rule: on the live path every module stays below a few milliseconds average per block (a few percent of one core). A module that exceeds the budget does not leave the chain; it drops to the per-file pre-processing layer. The live-first experience decision is kept.
- Version discipline: frozen v1-v7 stay exactly as they are and are never overwritten; new work goes forward on the modular skeleton as v8+.
- License: the product is commercial; GPL code in papers is not copied. The method is read from the paper and rewritten clean-room.

Summary: for live integration the cleanest candidate is gorav's decoder-to-sink PCM path (a byte interface close to a C ABI, a precedent for in-place processing exists). For quick product value, per-file offline processing. A custom DSP on the mpv path needs a filter patch in the mpv build.
