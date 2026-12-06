import Foundation

/// P29-CHROME (DR-0019): pure Swift value-type state model re-expressing the
/// state/adaptive layer of photon-chrome.lua v1.1 (instinct main
/// archive/gor/Resources/vendor/mpv/scripts/photon-chrome.lua, 826 lines,
/// SHA256 d0ebe78af3dd3d2ed13bdd7d2f0960f7803cf31e709b96a40191c78285ee92ca)
/// under the chrome owner's pinned boundaries (relayed 00:28):
/// Foundation only, no AppKit/CoreGraphics, no mpv IPC, no glsl-shaders
/// property writes, no OSD, no file/shader path resolution. The Lua script
/// remains authoritative; this model is inert until the golden vectors pass
/// in the gor lane. All mpv-facing side effects, script messages, the scene
/// feed payload format, chrome view layout and the SubtitleView SDR pin stay
/// with the gor structure writer.
///
/// Seam names are the owner's frozen ones: ChromeStateModel (tracker),
/// ChromeSceneSample (input), ChromeResolvedState (output),
/// ChromeToggleEvent / ChromeToggleState (toggles). The sample carries
/// saturation/contrast in addition to the pinned hue/isCut labels because the
/// source's strength/contrast resolution consumes them; they default to the
/// source's neutral values so `ChromeSceneSample(hue:isCut:)` compiles as
/// pinned.

/// Scene sample input. hue is the normalized 0..1 wheel value (0=red), nil
/// when the frame has no usable hue (HDR path or uncomputable) - the source's
/// nil contract, never a fabricated 0. saturation uses the source's -1 HDR
/// sentinel for "no saturation data". contrast/motion/peak follow the feed;
/// only saturation/contrast drive resolution today.
