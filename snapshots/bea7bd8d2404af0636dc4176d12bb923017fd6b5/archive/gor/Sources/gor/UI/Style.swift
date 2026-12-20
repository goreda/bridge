// UI/Style.swift
// UI style: photon font metrics, variation broadcaster, adaptive color and icon bar fit.
// Uses: AppKit, CoreText, QuartzCore, App, Stereo, Camera, Modes, Player, Foundation
// Engine: none
import AppKit
import CoreText
import Darwin
import Foundation
import IOKit
import QuartzCore

// Power the CPU percentages cannot see. Both readings are available without
// root: proc_pid_rusage(RUSAGE_INFO_V4) reports this process's own energy in
// nanojoules, and IOAccelerator's PerformanceStatistics reports device-wide GPU
// utilization. ProcessInfo.thermalState is deliberately not the signal here: it
// read .nominal for the whole 2160p session whose chassis reached 92 C, so it
// carries no information about that failure.
//
// Field names and pointer type come from sys/resource.h, not from memory:
// rusage_info_v4 carries ri_billed_energy and ri_serviced_energy, and ri_energy_nj
// does not exist on v4 at all (it arrives with v6). rusage_info_t is `void *`, so
// the buffer proc_pid_rusage wants is a pointer to an optional of it.
enum HeatPower {
    static func energyNJ() -> String {
        var info = rusage_info_v4()
        let rc = withUnsafeMutablePointer(to: &info) { p -> Int32 in
            p.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                proc_pid_rusage(getpid(), RUSAGE_INFO_V4, $0)
            }
        }
        guard rc == 0 else { return "n/a" }
        return String(info.ri_billed_energy + info.ri_serviced_energy)
    }

    static func gpuUtilPct() -> String {
        guard let match = IOServiceMatching("IOAccelerator") else { return "n/a" }
        let service = IOServiceGetMatchingService(kIOMainPortDefault, match)
        guard service != 0 else { return "n/a" }
        defer { IOObjectRelease(service) }
        guard let props = IORegistryEntryCreateCFProperty(service, "PerformanceStatistics" as CFString,
                                                          kCFAllocatorDefault, 0)?.takeRetainedValue()
                as? [String: Any],
              let util = props["Device Utilization %"] as? Int else { return "n/a" }
        return String(util)
    }
}

// MARK: - PhotonFont.swift

// ================================================================
//  PhotonFont.swift - measurement-driven font metrics, single source
//  Owns: all font metrics (charW/capH/charH/lineH/pad/gap), axis
//  discovery/mapping/reverse, driven-font caches, LayoutEngine
//  Answers: I18 I19 I20 I21 I22 I23 I39
//  Contract: every layout px derives from these metrics (I23)
// ================================================================

enum PhotonFont {

    // MARK: - User-tunable constants

    static var pointSize: CGFloat {
        // screenH is read live on every access (a display change must be
        // reflected immediately); only the expensive part — building the
        // 100pt probe font and measuring its cap height — is cached,
        // keyed by font name (_capH100).
        let screenH = NSScreen.main?.frame.height ?? 1440
        guard let name = _fontName else { return screenH / 42 }

        let capH = capH100(for: name)

        // capH at 100pt → target capH at screenH, scaled proportionally
        let targetCapH = screenH * 0.015
        let result = targetCapH * (100 / capH)

        return max(12, min(62, result))
    }  // pt

    /// Cap height of the current font at 100pt, cached per font name.
    /// pointSize is read per redraw (SeekBar derives its whole geometry
    /// from it), and CTFontCreateWithName + CTFontGetCapHeight on every
    /// access was the dominant cost of those reads. Cleared by
    /// invalidateCache() (loadFromURL calls it).
    private static var _capH100: (name: String, capH: CGFloat)?
    private static func capH100(for name: String) -> CGFloat {
        if let c = _capH100, c.name == name { return c.capH }
        let probeFont = CTFontCreateWithName(name as CFString, 100, nil)
        let capH = CTFontGetCapHeight(probeFont)
        _capH100 = (name, capH)
        return capH
    }
    static var tracking:   Double  = 0.0  // em - letter spacing (0 none, 0.1 wide)
    static var leading:    Double  = 0.0  // pt - extra inter-line spacing (negative overlaps; lineH floor = charH)
    static var padRatio:   Double  = 0.8  // x capH - edge padding
    static var gapRatio:   Double  = 0.0  // x capH - inter-element spacing

    /// Canonical 2D design canvas for chrome. The owner's measured 3D mockup
    /// content is 817x461; with the 960x540 canvas' scaled spine/sidebar and
    /// pads, its clear content matches that design surface. This is not a
    /// minimum window size and not the film tilt/zoom scale.
    static let chromeDesignCanvasSize = CGSize(width: 960, height: 540)
    static private(set) var chromeScale: CGFloat = 1

    /// The chrome scale ceiling is the design scale, never a function of the screen or the window.
    /// Owner 2026-12-14, after the fullscreen regression: the UI grows with the film frame in its
    /// BOUNDS; the type does not grow with it. 0036 derived the ceiling from the screen size, so in
    /// fullscreen the scale rose above 1 and the font grew with the window. That patch is reverted;
    /// this constant is the rule it broke, in one place, so a later derivation has to delete it.
    static let chromeScaleCeiling: CGFloat = 1

    /// Local layout scale from the pre-tilt film rail to the design canvas.
    /// Delivery's film snapshot applies tilt/zoom once, after this layout.
    /// Owner 2026-11-12 (relayed by main after the 194m shrink): small-rail chrome came out a bit
    /// too small, so the raw rail/canvas ratio is opened back up by a measured factor. Owner 13:47
    /// (after 194p): still a bit small overall, so the factor opens from 1.12 to 1.25. The
    /// measured ceiling is the smallest Delivery SBS rail (159x89.4): with the 13:47 pad x 1 3D
    /// corner grid, 1.25 clears with ~15 px of center air; ~1.37 would collide. Rails at or above
    /// the design canvas stay capped at 1, so nothing grows past the canonical size.
    static let chromeSmallRailUplift: CGFloat = 1.25
    static func chromeLayoutScale(for rail: CGRect) -> CGFloat {
        guard rail.width > 1, rail.height > 1 else { return 1 }
        return min(chromeScaleCeiling, min(rail.width / chromeDesignCanvasSize.width,
                          rail.height / chromeDesignCanvasSize.height) * chromeSmallRailUplift)
    }

    /// The chrome rail (Mimar block 2452 A3, owner 2026-12-14; clip target owner 22:50). The rail is the
    /// picture clipped to the box it is drawn in: the window content rect in window mode, the screen in
    /// fullscreen. Horizontally the rail is the picture itself until it reaches that box, so the chrome keeps
    /// sitting on the film's left and right edges while the frame grows past them. Vertically it stops at the
    /// box, so the chrome's extent grows with the picture height until it fills the window and no further. A
    /// 9:16 picture is additionally held to half the box width, and the shortened band stays centred on the
    /// picture. The clamp is a no-op unless the picture is larger than the box, which is the zoomed case it
    /// exists for. The scale is not this function's business: chromeLayoutScale still caps at chromeScaleCeiling.
    static func chromeRail(for picture: CGRect, screen: CGSize) -> CGRect {
        guard screen.width > 1, screen.height > 1, picture.width > 1, picture.height > 1 else { return picture }
        let portrait = picture.height > picture.width
        // R3 (owner 2026-12-14 13:17): the picture keeps zooming past the screen; the rail stops on both
        // axes, so the horizontal extent is the picture clipped to the screen width as the vertical one
        // already was. Until 2026-12-14 the landscape width was the picture's own width, which let a
        // zoomed rail run off the screen (V2 2276, V3 3072 on a 2048 screen).
        let width  = portrait ? min(picture.width, screen.width * 0.5) : min(picture.width, screen.width)
        let height = min(picture.height, screen.height)
        // Symmetric with y (owner 23:00): an off-centre or panned zoom left the rail outside the box
        // horizontally while the vertical axis was already pinned. The rail slides into the box instead.
        let x = min(max(picture.midX - width * 0.5, 0), screen.width - width)
        let y = min(max(picture.midY - height * 0.5, 0), screen.height - height)
        return CGRect(x: x, y: y, width: width, height: height)
    }

    /// R5 (owner 2026-12-14 13:17): the rail turns with the picture, manual rotate or head tracker, and
    /// its outer bounding box stays inside the screen. The shrink is one uniform factor about the rail's
    /// centre with the aspect kept, so the rail returns to full size as the angle returns to zero and no
    /// part of it ever leaves the screen. At zero degrees it is the identity, which is why the unrotated
    /// path keeps calling chromeRail(for:screen:).
    static func chromeRail(for picture: CGRect, screen: CGSize, rotationDegrees: CGFloat) -> CGRect {
        let rail = chromeRail(for: picture, screen: screen)
        guard screen.width > 1, screen.height > 1, rail.width > 1, rail.height > 1 else { return rail }
        let theta = abs(rotationDegrees.truncatingRemainder(dividingBy: 360)) * CGFloat.pi / 180
        let c = abs(CGFloat(cos(Double(theta)))), s = abs(CGFloat(sin(Double(theta))))
        let bboxW = rail.width * c + rail.height * s
        let bboxH = rail.width * s + rail.height * c
        guard bboxW > 1, bboxH > 1 else { return rail }
        let shrink = min(1, min(screen.width / bboxW, screen.height / bboxH))
        guard shrink < 1 else { return rail }
        let w = rail.width * shrink, h = rail.height * shrink
        return CGRect(x: rail.midX - w * 0.5, y: rail.midY - h * 0.5, width: w, height: h)
    }

    /// Block 2502h: the vr180-look zoom as a magnification. vr180-look.lua:46 sets the base horizontal fov at 135
    /// degrees and :48 makes manual_fov a delta on it; :87-88 clamp the sum to [22.5, 157.5] (vr_f 45). A pinhole
    /// camera at a narrower fov puts the same picture on more of the screen: tan(67.5) / tan(fov/2).
    static func vrFovScale(manualFov: Double) -> CGFloat {
        guard manualFov.isFinite, manualFov < -0.01 else { return 1 }
        let fov = min(157.5, max(22.5, 135.0 + manualFov))
        return CGFloat(tan(135.0 * Double.pi / 360) / tan(fov * Double.pi / 360))
    }

    static func setChromeLayoutScale(_ scale: CGFloat) {
        let safe = scale.isFinite ? scale : 1
        let next = max(0.000001, min(chromeScaleCeiling, safe))
        guard abs(next - chromeScale) > 0.0001 else { return }
        chromeScale = next
        // Geometry and fonts land on this same physical-window receipt.
        LayoutEngine.shared.notifyFontChanged(immediate:true)
        VariationBroadcaster.shared.poke()
    }

    /// Scale a design-space offset that is not itself a named font metric.
    static func chromeValue(_ value: CGFloat) -> CGFloat { value * chromeScale }

    /// Fonts loaded from fontsDirName/"sixa"/ get their axes auto-reversed;
    /// fonts anywhere else (fonts/ root or any other subfolder) are isolated
    /// from this behavior. Checked in loadFromURL against loadURL's path.
    static let reversedFontSubdir: String = "sixa"

    /// True if `url` sits under fontsDirName/reversedFontSubdir/ (path-prefix
    /// check, includes nested subfolders of it).
    private static func isInReversedFontSubdir(_ url: URL) -> Bool {
        guard let fontsBase = GORResources.fonts() else { return false }
        let sixaDir = fontsBase
            .appendingPathComponent(reversedFontSubdir)
            .resolvingSymlinksInPath()
            .standardizedFileURL
        let candidate = url.resolvingSymlinksInPath().standardizedFileURL
        let sixaComponents = sixaDir.pathComponents
        let candidateComponents = candidate.pathComponents
        guard candidateComponents.count > sixaComponents.count else { return false }
        return Array(candidateComponents.prefix(sixaComponents.count)) == sixaComponents
    }

    /// When true, the first access to fontName (effectively app launch) picks
    /// a random supported file from fonts/ and loads it with isDefault: true.
    /// When false, defaultFontFile always loads. See header for the full flow.
    static let randomFontOnStartup: Bool = true

    // MARK: - Font directories

    // Single source of truth for the path both fontName (default load) and
    // pickRandomFontURL (randomFontOnStartup) read from.
    static let fontsDirName:    String = "fonts"
    static let defaultFontFile: String = "Exposure-VAR.ttf"

    // MARK: - Font loader

    /// Supported formats: ttf, otf, woff, woff2. Falls back to system
    /// monospace on failure. isDefault: true auto-promotes the variable-font
    /// mapping without opening the panel; isDefault: false (drag-drop) stages
    /// it in _pendingAutoMapping and lets PPController open the panel.
    @discardableResult
    static func loadFromURL(_ url: URL, isDefault: Bool = false) -> Bool {
        let ext = url.pathExtension.lowercased()
        let loadURL: URL
        if ext == "woff" || ext == "woff2" {
            guard let converted = convertWOFF(url) else { return false }
            loadURL = converted
        } else {
            loadURL = url
        }

        if let prev = _registeredFontURL {
            CTFontManagerUnregisterFontsForURL(prev as CFURL, .process, nil)
        }

        var error: Unmanaged<CFError>?
        registrationAttemptCount += 1
        guard CTFontManagerRegisterFontsForURL(loadURL as CFURL, .process, &error) else {
            if let e = error?.takeRetainedValue() {
                print("[PhotonFont] Registration error: \(e)")
            }
            return false
        }

        guard let descs = CTFontManagerCreateFontDescriptorsFromURL(loadURL as CFURL) as? [CTFontDescriptor],
              let name  = CTFontDescriptorCopyAttribute(descs[0], kCTFontNameAttribute) as? String
        else { return false }

        _fontName = name
        _registeredFontURL = loadURL
        _failedLoadURLs = []

        _axisRanges = discoverAxes(url: loadURL)
        clearAxisMapping()

        if !_axisRanges.isEmpty {
            let auto = buildAutoMapping()
            if isDefault {
                applyAxisMapping(auto)
                let reversed = isInReversedFontSubdir(loadURL)
                if reversed {
                    for tag in _axisRanges.keys {
                        reversedAxes.insert(tag)
                    }
                }
                print("[PhotonFont] Default font - auto-mapping applied (panel not opened), reversed=\(reversed) (\(reversedFontSubdir)/ isolation)")
            } else {
                _pendingAutoMapping = auto
            }
        }

        invalidateCache()
        LayoutEngine.shared.notifyFontChanged()
        // Driven listeners fan out only on mouse/audio motion; poke once so
        // every surface re-applies the new face immediately, mouse still or
        // not. Hopped to main because listeners touch views.
        DispatchQueue.main.async { VariationBroadcaster.shared.poke() }
        let tagNames = _axisRanges.keys.map { fourCC($0) }
        let mappingDesc = axisMapping.isEmpty ? "(empty)" : axisMapping.map { "signal\($0.key)→[\($0.value.map { fourCC($0) }.joined(separator: ","))]" }.joined(separator: ", ")
        let pendingDesc = _pendingAutoMapping.isEmpty ? "(empty)" : _pendingAutoMapping.map { "\($0.key)→[\($0.value.map { fourCC($0) }.joined(separator: ","))]" }.joined(separator: ", ")
        print("[PhotonFont] Loaded: \(name) - axes: \(tagNames), mapping: \(mappingDesc), pending: \(pendingDesc)")
        return true
    }

    /// Drops all cached metrics and driven-font instances; call after any
    /// font-affecting change so subsequent lookups rebuild against the new state.
    static func invalidateCache() {
        _failedLoadURLs = []
        _metrics = nil
        _cache = [:]
        _nsCache = [:]
        _cacheClock = 0
        _cacheIndex = [:]
        _capH100 = nil
        _faceFont = nil
        _faceFontName = nil
        _plainCache = [:]
        _plainCacheName = nil
        _twoDigitW = nil
        _widestChrome = nil
    }

    // MARK: - Axis system
    //
    //  Signal-index system: axisMapping is [signalIndex: tagSet]; the key
    //  is the signal index, the value the axis tags that signal drives
    //  (a weight set - multiple tags can share one signal).
    //  I18: no AxisRole enum, no drivenAxisOrder, no TAG_* constants -
    //  each font writes its own axis universe into _axisRanges.

    /// Signal index → axis tag set. Keys: 0 = audio+prox, 1 = soft-prox,
    /// 2 = inv-prox, 3 = hard-prox, 4 = audio, 5+ ... . Multiple tags may
    /// share one signal index (weight-set behavior).
    static private(set) var axisMapping: [Int: Set<Int>] = [:]

    /// Computed by loadFromURL but not yet committed to axisMapping.
    /// Panel Esc     → promoted via promotePendingMapping().
    /// Panel confirm → user's choice is written via applyAxisMapping(), which resets this to empty.
    static private(set) var _pendingAutoMapping: [Int: Set<Int>] = [:]

    /// True when a variable font is loaded but has no mapping yet.
    /// PPController watches this flag to open the panel.
    /// Drag-drop (custom) leaves _pendingAutoMapping set and axisMapping empty → true.
    /// Default load (isDefault: true) fills axisMapping immediately → false, panel stays closed.
    static var needsAxisMapping: Bool {
        !_axisRanges.isEmpty && axisMapping.isEmpty
    }

    /// Promotes the auto-mapping when the user dismisses the panel (Esc).
    /// Called from SpineUI.showAxisMapping's onDismiss callback.
    static func promotePendingMapping() {
        guard !_pendingAutoMapping.isEmpty else { return }
        applyAxisMapping(_pendingAutoMapping)
        _pendingAutoMapping = [:]
        print("[PhotonFont] Pending auto-mapping promoted -> variation active")
    }

    /// Commits a user- or auto-generated mapping to axisMapping.
    static func applyAxisMapping(_ mapping: [Int: Set<Int>]) {
        axisMapping = mapping
        _pendingAutoMapping = [:]
        let desc = mapping
            .sorted { $0.key < $1.key }
            .map { "signal\($0.key)→[\($0.value.map { fourCC($0) }.joined(separator: ","))]" }
            .joined(separator: ", ")
        invalidateCache()
        LayoutEngine.shared.notifyFontChanged()
        DispatchQueue.main.async { VariationBroadcaster.shared.poke() }
        print("[PhotonFont] Axis mapping applied: \(desc)")
    }

    /// I22: wght->0, SIZE->1, ROTA->2 when present. Remaining axes are
    /// sorted by range size descending (widest ~ most important) and take
    /// the lowest free signal index scanning from 0 - so with no known
    /// tags the most important axis lands on signal 0 (the audio+proximity
    /// blend) and a single-axis font needs no special case.
    static func buildAutoMapping() -> [Int: Set<Int>] {
        let wghtTag: Int = 0x77676874
        let sizeTag: Int = 0x53495A45
        let rotaTag: Int = 0x524F5441

        var mapping: [Int: Set<Int>] = [:]
        var used: Set<Int> = []

        // 1) Known tags take their canonical signal index
        if _axisRanges[wghtTag] != nil { mapping[0] = [wghtTag]; used.insert(wghtTag) }
        if _axisRanges[sizeTag] != nil { mapping[1] = [sizeTag]; used.insert(sizeTag) }
        if _axisRanges[rotaTag] != nil { mapping[2] = [rotaTag]; used.insert(rotaTag) }

        // 2) Remaining axes: lowest free signal index scanning from 0,
        //    so with 0-2 filled this starts at 3, with none matched at 0.
        var nextIndex = 0
        let remaining = _axisRanges.keys
            .filter { !used.contains($0) }
            .sorted { abs(_axisRanges[$0]!.max - _axisRanges[$0]!.min) >
                      abs(_axisRanges[$1]!.max - _axisRanges[$1]!.min) }
        for tag in remaining {
            while mapping[nextIndex] != nil { nextIndex += 1 }
            mapping[nextIndex] = [tag]
            nextIndex += 1
        }

        return mapping
    }

    /// Clears the user mapping (e.g. when reverting to the default font).
    static func clearAxisMapping() {
        axisMapping = [:]
        _pendingAutoMapping = [:]
    }

    /// All axis ranges for the current font: [tag: (min, max, default)]
    static private(set) var _axisRanges: [Int: (min: Double, max: Double, def: Double)] = [:]

    /// Whether the current font exposes this axis.
    static func hasAxis(_ tag: Int) -> Bool { _axisRanges[tag] != nil }

    /// Clamps a value to the axis's range; passes through unchanged if the range is unknown.
    static func clamp(tag: Int, value: Double) -> Double {
        guard let r = _axisRanges[tag] else { return value }
        return Swift.max(r.min, Swift.min(r.max, value))
    }

    // MARK: - Axis direction (reverse)
    //
    //  reversedAxes is keyed by axis tag, not signal index - one signal can
    //  drive multiple tags (weight-set) and each axis gets its own reverse
    //  toggle in the panel. loadFromURL/clearAxisMapping never touch this
    //  set: reverse state is tied to tag identity and carries over when the
    //  same tag reappears in a reloaded font.

    /// Set of reversed axis tags. Read when the panel opens, written on
    /// commit via applyReversedAxes(_:).
    static private(set) var reversedAxes: Set<Int> = []

    /// Whether this axis is reversed.
    static func isReversed(_ tag: Int) -> Bool { reversedAxes.contains(tag) }

    /// Toggles a single axis's reverse state.
    static func toggleReversed(_ tag: Int) {
        if reversedAxes.contains(tag) { reversedAxes.remove(tag) }
        else { reversedAxes.insert(tag) }
    }

    /// Called on panel commit — writes all of the user's reverse-toggle
    /// choices at once, mirroring applyAxisMapping(_:)'s stage → confirm →
    /// commit flow for signal mapping.
    static func applyReversedAxes(_ tags: Set<Int>) {
        reversedAxes = tags
    }

    /// Called from PPController; shows the mapping UI via SpineUI.showAxisMapping.
    static func presentAxisMapping() {
        guard let spineUI = (NSApp.delegate as? AppDelegate)?.controller?.spineUI else { return }
        let axes = axesForMapping()
        guard !axes.isEmpty else { return }
        let auto = _pendingAutoMapping.isEmpty ? buildAutoMapping() : _pendingAutoMapping

        spineUI.showAxisMapping(
            axes: axes,
            autoMapping: auto,
            reversedAxes: reversedAxes,
            onComplete: { mapping, reversed in
                applyAxisMapping(mapping)
                applyReversedAxes(reversed)
                let desc = mapping
                    .sorted { $0.key < $1.key }
                    .map { "signal\($0.key)→[\($0.value.map { fourCC($0) }.joined(separator: ","))]" }
                    .joined(separator: ", ")
                let reversedDesc = reversed.isEmpty ? "(empty)" : reversed.map { fourCC($0) }.joined(separator: ", ")
                print("[PhotonFont] Mapping complete: \(desc), reversed: \(reversedDesc)")
            },
            onDismiss: {
                promotePendingMapping()
            }
        )
    }

    /// Axis list to present to the user — (tag, display label) pairs.
    static func axesForMapping() -> [(tag: Int, name: String)] {
        guard let url = _registeredFontURL,
              let descs = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor],
              let desc  = descs.first else { return [] }
        let font = CTFontCreateWithFontDescriptor(desc, 12, nil)
        guard let rawAxes = CTFontCopyVariationAxes(font) as? [[String: Any]] else { return [] }

        return rawAxes.compactMap { dict -> (tag: Int, name: String)? in
            guard let tag = dict[kCTFontVariationAxisIdentifierKey as String] as? Int else { return nil }
            let rawName = (dict[kCTFontVariationAxisNameKey as String] as? String) ?? fourCC(tag)
            return (tag: tag, name: axisLabel(tag: tag, name: rawName))
        }
    }

    /// Dropdown label — currently just the raw CT axis name.
    static func axisLabel(tag: Int, name: String) -> String { name }

    // MARK: - Derived dimensions (do not edit)
    // I23: all layout px derive from these; no hardcoded px in any layout path.

    static var charW:      CGFloat { metrics.charW }
    /// Cap height — pure uppercase height (no leading, no ascender/descender).
    /// Drives padding and gap calculations.
    static var capH:       CGFloat { metrics.capH }
    /// Full typographic height = ascent + descent. A CATextLayer frame at this
    /// height never clips. Unaffected by leading.
    static var charH:      CGFloat { metrics.charH }
    /// Line step = charH + leading (pt). Negative leading overlaps; floor = charH.
    /// CATextLayer frame height is always charH — only the layout step changes.
    static var lineH:      CGFloat { max(metrics.charH, metrics.charH + CGFloat(leading)) }
    static var pad:        CGFloat { metrics.capH * CGFloat(padRatio) }
    static var gap:        CGFloat { metrics.capH * CGFloat(gapRatio) }
    static var trackingPx: CGFloat { metrics.charW * CGFloat(tracking) }
    /// SeekBar dot radius — capH × 0.07. "." advance width varies too much
    /// across fonts to use directly; the capH ratio scales consistently with
    /// sidebar font size instead. ~1.7px radius / 3.4px diameter at
    /// pointSize=25. SeekBar.solidW = capH × 0.035 (half of this).
    static var dotRadius:  CGFloat { metrics.dotRadius }

    static var size:       CGFloat { pointSize }
    static var charWidth:  CGFloat { charW }

    /// Collapsed (single-char) button width — font charW + gap.
    /// Used by TrafficTextBtn / VolumeSliderBtn idle state.
    static var collapsedBtnW: CGFloat { charW + gap }

    /// Expanded (full-text) button width — measured pixel width of the text
    /// plus two pads. Re-measures automatically on font change; replaces a
    /// hardcoded 220.
    static func expandedBtnW(for text: String) -> CGFloat {
        let attrs: [NSAttributedString.Key: Any] = [.font: ns(), .kern: trackingPx]
        let measured = (text as NSString).size(withAttributes: attrs).width
        return max(measured + pad * 2, collapsedBtnW)
    }

    // MARK: - Chrome-scoped typography
    //
    // Subtitles keep the canonical metrics above. Every chrome surface uses
    // this same locally scaled family, so layout measurements and glyph sizes
    // cannot diverge inside a panel, button, or CATextLayer.
    static var chromeCharW:      CGFloat { charW * chromeScale }
    static var chromeCapH:       CGFloat { capH * chromeScale }
    static var chromeCharH:      CGFloat { charH * chromeScale }
    static var chromeLineH:      CGFloat { lineH * chromeScale }
    static var chromePad:        CGFloat { pad * chromeScale }
    static var chromeGap:        CGFloat { gap * chromeScale }
    static var chromeTrackingPx: CGFloat { trackingPx * chromeScale }
    static var chromeDotRadius:  CGFloat { dotRadius * chromeScale }
    static var chromeSize:       CGFloat { pointSize * chromeScale }
    static var chromeCharWidth:  CGFloat { chromeCharW }
    static var chromeTwoDigitW:  CGFloat { twoDigitW * chromeScale }
    static var chromeCollapsedBtnW: CGFloat { chromeCharW + chromeGap }

    /// Design-space inputs for PPController.reflowVideoFramePanel; it applies
    /// chromeValue once. Callers must not pre-scale these aliases.
    static var designPad:       CGFloat { pad }
    static var designTwoDigitW: CGFloat { twoDigitW }

    static func chromeExpandedBtnW(for text: String) -> CGFloat {
        let attrs: [NSAttributedString.Key: Any] = [.font: chromeNs(), .kern: chromeTrackingPx]
        let measured = (text as NSString).size(withAttributes: attrs).width
        return max(measured + chromePad * 2, chromeCollapsedBtnW)
    }

    // MARK: - Ink envelope (set spine-ink, owner 2026-12-04 19:10)
    //
    // Every chrome measurement above uses the face at its default axis values, while the driven chrome
    // (VariationBroadcaster -> ctDriven / nsDriven) moves every mapped axis across its whole range. A wide or heavy
    // instance then ran past the measured width and the CATextLayer cut it at its frame ("o görünmez sınırı dinamik
    // yapamaz mıyız? yüklü fontun en kalın geniş harfini destekleyebilsin"). The ink width is the text measured at the
    // widest instance the current mapping can reach. Layout, hit areas and the spine width keep the measured metrics
    // (the look does not change); only text layers are sized to the ink and may draw past their view.

    /// Wide and heavy letters and a digit; the per-axis choice (min or max) is the one that makes this wider.
    static let envelopeProbe = "MWmw@0"
    private static var _widestChrome: (key: String, font: NSFont)?

    /// The widest instance of the chrome face the axis mapping can drive, at chromeSize. Cached per font, size and
    /// mapped tags; one [FONT-ENVELOPE] line per new key (gor_direct.log).
    static func chromeWidestNs() -> NSFont {
        let s = chromeSize
        let base = nsBase(size: s)
        let tags = Set(axisMapping.values.flatMap { $0 }).filter { _axisRanges[$0] != nil }.sorted()
        guard !tags.isEmpty else { return base }
        let key = "\(fontName)|\(Double(s))|\(tags)"
        if let w = _widestChrome, w.key == key { return w.font }
        func face(_ vars: [Int: Double]) -> NSFont {
            NSFont(descriptor: base.fontDescriptor.addingAttributes([.variation: vars]), size: s) ?? base
        }
        func width(_ f: NSFont) -> CGFloat { (envelopeProbe as NSString).size(withAttributes: [.font: f]).width }
        var vars: [Int: Double] = [:]
        for tag in tags {
            guard let r = _axisRanges[tag] else { continue }
            var lo = vars; lo[tag] = r.min
            var hi = vars; hi[tag] = r.max
            vars[tag] = width(face(hi)) >= width(face(lo)) ? r.max : r.min
        }
        let font = face(vars)
        _widestChrome = (key, font)
        let desc = vars.sorted { $0.key < $1.key }.map { "\(fourCC($0.key))=\(String(format: "%.1f", $0.value))" }.joined(separator: ",")
        print("[FONT-ENVELOPE] font=\(fontName) size=\(String(format: "%.1f", Double(s))) widest=\(desc) probe_default=\(String(format: "%.1f", Double(width(base)))) probe_widest=\(String(format: "%.1f", Double(width(font))))")
        return font
    }

    /// Text width at the widest driven instance plus the two pads, never less than chromeExpandedBtnW.
    static func chromeInkW(for text: String) -> CGFloat {
        let attrs: [NSAttributedString.Key: Any] = [.font: chromeWidestNs(), .kern: chromeTrackingPx]
        let ink = (text as NSString).size(withAttributes: attrs).width + chromePad * 2
        return max(ink, chromeExpandedBtnW(for: text))
    }

    /// Set chrome-ink-surround (owner 2026-12-04 20:38: the fix reaches every surface, not only the spine): the bare text
    /// width at the widest driven instance, no pads, for text layers that sit in a fixed typographic cell (sidebar timecode,
    /// 3D corner controls, crosshair, dropdown rows). Layout never reads it; only text layer frames do.
    static func chromeInkTextW(for text: String) -> CGFloat {
        let attrs: [NSAttributedString.Key: Any] = [.font: chromeWidestNs(), .kern: chromeTrackingPx]
        return ceil((text as NSString).size(withAttributes: attrs).width)
    }

    // MARK: - Font construction

    /// Base CTFont, no variation. The wght/SIZE/ROTA parameters are a
    /// temporary bridge (I20 - do not remove yet) that maps through
    /// axisMapping, kept for legacy callers (MusicPanel, SidebarUI, SpineUI).
    static func ct(size s: CGFloat? = nil,
                   wght: Double? = nil,
                   SIZE: Double? = nil,
                   ROTA: Double? = nil) -> CTFont {
        let sz = s ?? pointSize
        let hasVars = wght != nil || SIZE != nil || ROTA != nil

        if !hasVars {
            return ctPlain(size: sz)
        }

        let vars = buildVarsBridge(wght: wght, SIZE: SIZE, ROTA: ROTA)
        let key = cacheKey(vars: vars, size: sz)
        if let cached = _cache[key] { touchCacheEntry(key); return cached }

        let desc = CTFontDescriptorCreateWithAttributes([
            kCTFontNameAttribute: fontName as CFString,
            kCTFontVariationAttribute: vars as CFDictionary
        ] as CFDictionary)
        let font = CTFontCreateWithFontDescriptor(desc, sz, nil)
        _cache[key] = font
        noteCacheInsertion(key)
        return font
    }

    /// Resolve the selected face through CoreText if NSFont's name lookup
    /// fails. This keeps the fallback path aligned with ctPlain rather than
    /// silently switching chrome to the system font. A name-lookup miss is
    /// a possible failure mode, not a measured cause of the owner report.
    private static func nsBase(size sz: CGFloat) -> NSFont {
        if let f = NSFont(name: fontName, size: sz) { return f }
        return CTFontCreateWithName(fontName as CFString, sz, nil) as NSFont
    }

    static func ns(size s: CGFloat? = nil,
                   wght: Double? = nil,
                   SIZE: Double? = nil,
                   ROTA: Double? = nil) -> NSFont {
        let sz = s ?? pointSize
        let hasVars = wght != nil || SIZE != nil || ROTA != nil
        let base = nsBase(size: sz)
        guard hasVars else { return base }
        let vars = buildVarsBridge(wght: wght, SIZE: SIZE, ROTA: ROTA)
        let key = cacheKey(vars: vars, size: sz)
        if let cached = _nsCache[key] { touchCacheEntry(key); return cached }

        let desc = base.fontDescriptor.addingAttributes([
            .variation: vars
        ])
        let font = NSFont(descriptor: desc, size: sz) ?? base
        _nsCache[key] = font
        noteCacheInsertion(key)
        return font
    }

    static func chromeCt(size s: CGFloat? = nil,
                         wght: Double? = nil,
                         SIZE: Double? = nil,
                         ROTA: Double? = nil) -> CTFont {
        ct(size: s ?? chromeSize, wght: wght, SIZE: SIZE, ROTA: ROTA)
    }

    static func chromeNs(size s: CGFloat? = nil,
                         wght: Double? = nil,
                         SIZE: Double? = nil,
                         ROTA: Double? = nil) -> NSFont {
        ns(size: s ?? chromeSize, wght: wght, SIZE: SIZE, ROTA: ROTA)
    }

    static func chromeNsBase(size sz: CGFloat) -> NSFont { nsBase(size: sz) }

    static func chromeCt(vars: [Int: Double], size sz: CGFloat? = nil) -> CTFont {
        ct(vars: vars, size: sz ?? chromeSize)
    }

    static func chromeCtDriven(p: CGFloat, t_audio: Double, size sz: CGFloat? = nil) -> CTFont {
        ctDriven(p: p, t_audio: t_audio, size: sz ?? chromeSize)
    }

    static func chromeNsDriven(p: CGFloat, t_audio: Double, size sz: CGFloat? = nil) -> NSFont {
        nsDriven(p: p, t_audio: t_audio, size: sz ?? chromeSize)
    }

    /// Face-only CTFont - no variation axes, one cached instance per font
    /// name, for CATextLayer sites that render the same face at many sizes
    /// through the layer's own fontSize.
    /// I39: render-only, never for measurement (ct()/ctPlain(size:)/ns()
    /// own that). Reads `fontName` (not _fontName) so the lazy first-load
    /// side effect is preserved; cleared by invalidateCache().
    static func ctFace() -> CTFont {
        let name = fontName
        if let f = _faceFont, _faceFontName == name { return f }
        let f = CTFontCreateWithName(name as CFString, pointSize, nil)
        _faceFont = f
        _faceFontName = name
        return f
    }

    /// Exact-size plain (no variation) CTFont from a small bounded cache.
    /// Keyed by the size's bit pattern; on overflow the whole map is dropped
    /// (cap PlainCacheMaxEntries) - tiny, rebuilds are one CoreText call.
    /// Reads `fontName` (not _fontName) so the lazy first-load side effect
    /// is preserved.
    static func ctPlain(size sz: CGFloat) -> CTFont {
        let name = fontName
        if _plainCacheName != name {
            _plainCache.removeAll()
            _plainCacheName = name
        }
        let key = UInt64(sz.bitPattern)
        if let cached = _plainCache[key] { return cached }
        let font = CTFontCreateWithName(name as CFString, sz, nil)
        if _plainCache.count >= PlainCacheMaxEntries { _plainCache.removeAll() }
        _plainCache[key] = font
        return font
    }

    // MARK: - Display-property assignment guard
    //
    //  WHY: CATextLayer.font / NSTextField.font rebuild CoreText's
    //  typesetter on every assignment, even a same-instance reassignment,
    //  so 60fps listeners must not re-assign an unchanged font. Separate
    //  overloads per receiver type: CTFont/NSFont are only bridged, and a
    //  single common-type overload does not compile.

    /// Skips the assignment when the current layer font is CFEqual to font.
    /// Equal CoreText fonts need no typesetter rebuild, even when distinct objects.
    static func setIfChanged(_ font: CTFont, on layer: CATextLayer, file: StaticString = #fileID, line: Int = #line) {
        let same = layer.font.map { CFEqual($0 as! CTFont, font) } ?? false
        HeatTelemetry.noteFont(changed: !same, file, line)
        if !same { layer.font = font }
    }

    /// NSFont overload, for CATextLayer sites driven by nsDriven/ns.
    /// TRAP: layer.font holds a CTFont or an NSFont toll-free bridged to
    /// CTFont, so `as! CTFont` is a bridging cast - comparing via
    /// `as? NSFont` + `===` misses across the two representations of the
    /// same font and the guard passes through every tick.
    static func setIfChanged(_ font: NSFont, on layer: CATextLayer, file: StaticString = #fileID, line: Int = #line) {
        let same = layer.font.map { CFEqual($0 as! CTFont, font as CTFont) } ?? false
        HeatTelemetry.noteFont(changed: !same, file, line)
        if !same { layer.font = font }
    }


    /// NSTextField overload (PLabel and friends).
    static func setIfChanged(_ font: NSFont, on field: NSTextField) {
        guard field.font !== font else { return }
        field.font = font
    }

    // MARK: - Seek bar alignment

    static var twoDigitW: CGFloat {
        // Memoized on (fontName, pointSize, trackingPx): this re-measured the
        // same "00" string on every access, and it sits on hot paths
        // (barX(), sidebarWidth) that run once per redraw. pointSize is part
        // of the key, so a screen change (which pointSize reads live) still
        // recomputes. Cleared by invalidateCache().
        let name = fontName
        let ps   = pointSize
        let tk   = trackingPx
        if let c = _twoDigitW,
           c.fontName == name, c.pointSize == ps, c.trackingPx == tk {
            return c.width
        }
        let attrs: [NSAttributedString.Key: Any] = [
            .font: ns(),
            .kern: trackingPx,
        ]
        let w = ("00" as NSString).size(withAttributes: attrs).width
        _twoDigitW = (fontName: name, pointSize: ps, trackingPx: tk, width: w)
        return w
    }

    static var seekBarX: CGFloat {
        return twoDigitW - pad
    }

    // MARK: - Private state

    private static var _fontName: String?
    private static var _registeredFontURL: URL?
    /// Bounded-fallback latch (block 190m font repair): the URLs whose
    /// default-path load already failed; fontName does not re-attempt
    /// them. Cleared by invalidateCache() and by any successful
    /// loadFromURL. Bounded by the actual candidate count.
    private static var _failedLoadURLs: Set<URL> = []
    /// Test-observable count of registration attempts through loadFromURL
    /// (block 190m font repair); production behavior unchanged.
    static var registrationAttemptCount = 0

    // MARK: - Test-only font-load state reset (block 190m font repair)
    //
    //  invalidateCache() drops metrics/caches/latch but NOT the loaded
    //  font choice - it is not a font-state reset and must not be used as
    //  one. Each harness step is a fresh swift-test process, so resource
    //  tests isolate by process and reset to the explicit fresh state at
    //  start AND end; there is no partial snapshot/restore to pretend.
    //  Gated on XCTest being loaded: inert in the app, never a production
    //  reset API, never touches the user's font choice.
    static func resetFontLoadStateForTest() {
        guard NSClassFromString("XCTestCase") != nil else { return }
        if let prev = _registeredFontURL {
            CTFontManagerUnregisterFontsForURL(prev as CFURL, .process, nil)
        }
        _fontName = nil
        _registeredFontURL = nil
        _failedLoadURLs = []
        _axisRanges = [:]
        clearAxisMapping()
        reversedAxes = []
        invalidateCache()
    }
    private static var _metrics: Metrics?
    private static var _faceFont: CTFont?
    private static var _faceFontName: String?
    private static var _plainCache: [UInt64: CTFont] = [:]
    private static var _plainCacheName: String?
    private static let PlainCacheMaxEntries = 64
    private static var _twoDigitW: (fontName: String, pointSize: CGFloat, trackingPx: CGFloat, width: CGFloat)?

    // MARK: - Font cache
    //
    //  WHY: CTFontCreateWithFontDescriptor walks CoreText's TInstanceFont
    //  path and is too expensive to call every 60fps tick per listener.
    //  _cache maps a quantized variation-state key to the built font;
    //  LRU eviction (CacheMaxEntries) keeps the hot idle state pinned
    //  where FIFO would age it out. invalidateCache() clears all of this
    //  so a reloaded font never serves stale instances.
    private static var _cache: [String: CTFont] = [:]
    private static var _nsCache: [String: NSFont] = [:]
    private static var _cacheClock = 0
    /// key → last-use stamp (_cacheClock), so an LRU hit is O(1) (was an O(n) array shift + reindex per hit)
    /// and only a miss past the cap scans for the oldest stamp.
    private static var _cacheIndex: [String: Int] = [:]
    private static let CacheMaxEntries = 1024   // same key -> same font (identical output); only retention grows, ~75 listeners x audio states no longer thrash 256
    static let CacheQuantizationSteps: Double = { let v = UserDefaults.standard.double(forKey: "gor.heat.axisSteps"); return v >= 16 && v <= 128 ? v.rounded() : 128 }()  // default 128 (~0.008 per axis, identical to before); gor.heat.axisSteps 16...127 = coarser, fewer re-typesets (owner opt-in)

    /// Quantizes a driven-axis vars dict + size into a stable, coarse cache
    /// key. Sorted by tag so key construction is order-independent; each
    /// value is rounded to CacheQuantizationSteps buckets so near-identical
    /// continuous input (sub-pixel mouse motion, audio jitter) collapses onto
    /// the same key.
    private static func cacheKey(vars: [Int: Double], size: CGFloat) -> String {
        let quarter = (size * 4).rounded()
        let sizeBucket: String
        if let integer = Int(exactly: quarter) {
            sizeBucket = String(integer)
        } else {
            // Keep unrepresentable inputs distinct without a trapping Int cast.
            sizeBucket = "raw:\(size)"
        }
        guard !vars.isEmpty else { return "novars|\(sizeBucket)" }
        var parts: [String] = []
        parts.reserveCapacity(vars.count)
        for tag in vars.keys.sorted() {
            let v = vars[tag]!
            // WHY: normalize to [0,1] against the axis's own range so
            // CacheQuantizationSteps means the same granularity on every
            // axis (a fixed raw step barely quantizes a wide-range axis
            // like wght). Coupled: VariationBroadcaster.NoOpAudioThreshold
            // assumes this [0,1]-space quantization.
            let normalized: Double
            if let r = _axisRanges[tag], r.max > r.min {
                normalized = (v - r.min) / (r.max - r.min)
            } else {
                normalized = v
            }
            let q = (normalized * CacheQuantizationSteps).rounded() / CacheQuantizationSteps
            parts.append("\(tag):\(q)")
        }
        return parts.joined(separator: ",") + "|\(sizeBucket)"
    }

    /// Records a cache insertion for LRU eviction; evicts the least-recently-
    /// used entries once past CacheMaxEntries. Shared between the CTFont and
    /// NSFont caches — key collisions across the two dictionaries don't
    /// matter since they're stored separately; only the ordering list is shared.
    private static func noteCacheInsertion(_ key: String) {
        if _cacheIndex[key] != nil { return }
        _cacheClock += 1
        _cacheIndex[key] = _cacheClock
        while _cacheIndex.count > CacheMaxEntries {
            guard let evict = _cacheIndex.min(by: { $0.value < $1.value })?.key else { break }
            _cacheIndex.removeValue(forKey: evict)
            _cache.removeValue(forKey: evict)
            _nsCache.removeValue(forKey: evict)
        }
    }

    /// Marks `key` as most-recently-used; called on every cache HIT, not
    /// just insertion - that is what makes this LRU instead of FIFO (the
    /// idle state is inserted once but hit constantly). O(1): one stamp write.
    private static func touchCacheEntry(_ key: String) {
        guard _cacheIndex[key] != nil else { return }
        _cacheClock += 1
        _cacheIndex[key] = _cacheClock
    }

    private struct Metrics {
        let charW:     CGFloat  // "M" width (measured)
        let capH:      CGFloat  // CTFontGetCapHeight — pure uppercase height
        let charH:     CGFloat  // ascent + descent — clip-free typographic height
        let dotRadius: CGFloat  // "." glyph radius
    }

    static var fontName: String {
        if let n = _fontName { return n }
        // randomFontOnStartup: pick randomly from fonts/, falling back to
        // defaultFontURL if the folder is empty or unreadable. Otherwise, default directly.
        let url = (randomFontOnStartup ? pickRandomFontURL() : nil) ?? defaultFontURL
        // Bounded fallback (block 190m font repair): failed default-path
        // loads are latched per URL, so missing/unreadable fonts cost ONE
        // controlled attempt each instead of a per-access retry storm
        // (run9/run10: 860+ identical CoreText errors in one suite). The
        // SET matters: randomFontOnStartup reselects a candidate on every
        // access, so a single-URL latch would let alternating bad fonts
        // retry forever. invalidateCache() or any explicit successful load
        // re-arms the path.
        if !_failedLoadURLs.contains(url) {
            // isDefault: true auto-maps variable-font axes without opening the panel.
            _ = loadFromURL(url, isDefault: true)
            if _fontName == nil { _failedLoadURLs.insert(url) }
        }
        return _fontName ?? "Menlo-Regular"
    }

    /// Fixed default font URL, built from fontsDirName/defaultFontFile.
    static var defaultFontURL: URL {
        URL(fileURLWithPath: GORResources.fontsPath(defaultFontFile))
    }

    /// Picks a random supported font file (ttf/otf/woff/woff2) from fonts/.
    /// Returns nil if the folder is unreadable or has no supported files —
    /// the caller (fontName) falls back to defaultFontURL.
    static func pickRandomFontURL() -> URL? {
        guard let dirURL = GORResources.fonts() else { return nil }
        // fonts/ resolves through GORResources (a real directory in both
        // layouts) - enumerate it directly.
        let supportedExts: Set<String> = ["ttf", "otf", "woff", "woff2"]

        // Recursive: scans fonts/ root plus every child folder (e.g. fonts/sixa/).
        // sixa/ fonts get reversed-axis isolation but stay in the random pool —
        // see isInReversedFontSubdir.
        guard let enumerator = FileManager.default.enumerator(
            at: dirURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            print("[PhotonFont] randomFontOnStartup: fonts/ folder unreadable (enumerator could not be created) - \(dirURL.path)")
            return nil
        }

        var candidates: [URL] = []
        for case let fileURL as URL in enumerator {
            let isDir = (try? fileURL.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory ?? false
            if isDir { continue }
            if supportedExts.contains(fileURL.pathExtension.lowercased()) {
                candidates.append(fileURL)
            }
        }

        guard let pick = candidates.randomElement() else {
            print("[PhotonFont] randomFontOnStartup: no suitable font in fonts/ (including subfolders) - \(dirURL.path)")
            return nil
        }
        print("[PhotonFont] randomFontOnStartup: picked font - \(pick.path.replacingOccurrences(of: dirURL.path + "/", with: "")) (\(candidates.count) candidates, including subfolders)")
        return pick
    }


    private static var metrics: Metrics {
        if let m = _metrics { return m }
        let ct  = CTFontCreateWithName(fontName as CFString, pointSize, nil)
        // charW: measured via NSString "M" — most stable across variable-font weight changes
        let nsf = ns()
        let mW  = ("M" as NSString).size(withAttributes: [.font: nsf]).width
        // capH: the CTFont's actual cap height — font-specific, can differ from "M".height
        let capH = CTFontGetCapHeight(ct)
        // charH: ascent + |descent| — minimum frame height that contains all text
        let charH = CTFontGetAscent(ct) + abs(CTFontGetDescent(ct))
        // dotRadius: capH × 7% — see dotRadius property doc for why (advance
        // width varies too much across fonts to use directly).
        let dotR  = capH * 0.07
        let m = Metrics(charW: mW + 5, capH: capH, charH: charH, dotRadius: dotR)
        _metrics = m
        return m
    }

    // MARK: - Driven axis system
    //
    //  I19: fixed signal palette - 0=audio+prox, 1=soft-prox, 2=inv-prox,
    //  3=hard-prox, 4=audio, 5+ continues curve(p, power: 1.5 + i*0.5).
    //  axisMapping[signalIndex] is the tag set that signal drives.

    /// Maps t ∈ [0,1] to the axis tag's real range. t=0 → default (the font
    /// designer's intent), t=1 → max. If the axis is reversed
    /// (reversedAxes.contains(tag)), t is flipped (1-t) before the mapping —
    /// t=0 now lands on max, t=1 on default. All callers (buildVars,
    /// buildSVVars, and by extension ctDriven/nsDriven) pass through this one
    /// function, so reverse logic lives only here and in
    /// scaledValue(tag:tFull:). NOTE: buildVarsBridge does not call this — it
    /// clamps already-scaled literal values directly (e.g. wght: 900 for a
    /// static style), so it's unaffected by reverse. This is intentional
    /// (I22 — reverse applies only to the driven-signal pipeline).
    static func scaledValue(tag: Int, t: Double) -> Double {
        guard let r = _axisRanges[tag] else { return t }
        var tc = t.clamped(0, 1)
        if reversedAxes.contains(tag) { tc = 1.0 - tc }
        return r.def + tc * (r.max - r.def)
    }

    /// I21: full-range variant - t in [0,1] maps to [axisMin, axisMax],
    /// used by SubtitleView's signal-0 tag set (tFull). Reverse flips t
    /// here, so it applies automatically through buildVars/ctDriven/nsDriven.
    static func scaledValue(tag: Int, tFull t: Double) -> Double {
        guard let r = _axisRanges[tag] else { return t }
        var tc = t.clamped(0, 1)
        if reversedAxes.contains(tag) { tc = 1.0 - tc }
        return r.min + tc * (r.max - r.min)
    }

    /// Signal-index based variable builder.
    /// signalProvider: (signalIndex) → t [0,1]
    /// For each (signalIndex, tagSet) pair, gets t and writes scaledValue to every tag.
    static func buildVars(for mapping: [Int: Set<Int>],
                          signalProvider: (Int) -> Double) -> [Int: Double] {
        var vars: [Int: Double] = [:]
        for (signalIndex, tags) in mapping {
            let t = signalProvider(signalIndex)
            for tag in tags {
                vars[tag] = clamp(tag: tag, value: scaledValue(tag: tag, tFull: t))
            }
        }
        return vars
    }

    /// SubtitleView-specific helper.
    /// signal0T: tFull [0,1] — full-range (wght equivalent, signal index 0)
    /// signal1T: t [0,1]     — default-anchored (SIZE equivalent, signal index 1)
    /// signal2T: t [0,1]     — default-anchored (ROTA equivalent, signal index 2)
    ///
    /// Reads the tag sets from axisMapping[0/1/2]. Signal 0 uses
    /// scaledValue(tag:tFull:), signals 1/2 use scaledValue(tag:t:). Handles
    /// SV's tFull/t split directly — does not use ctDriven (I2).
    static func buildSVVars(signal0T: Double,
                            signal1T: Double,
                            signal2T: Double) -> [Int: Double] {
        var vars: [Int: Double] = [:]
        if let tags = axisMapping[0] {
            for tag in tags {
                vars[tag] = clamp(tag: tag, value: scaledValue(tag: tag, tFull: signal0T))
            }
        }
        if let tags = axisMapping[1] {
            for tag in tags {
                vars[tag] = clamp(tag: tag, value: scaledValue(tag: tag, t: signal1T))
            }
        }
        if let tags = axisMapping[2] {
            for tag in tags {
                vars[tag] = clamp(tag: tag, value: scaledValue(tag: tag, t: signal2T))
            }
        }
        return vars
    }

    /// Builds a CTFont from a vars dict (the result of buildSVVars or buildVars).
    /// Cache-first: quantized (vars, size) key checked before any CoreText call.
    /// See the "── FONT CACHE ──" block above for rationale.
    static func ct(vars: [Int: Double], size sz: CGFloat? = nil) -> CTFont {
        let s = sz ?? pointSize
        guard !vars.isEmpty else {
            return ctPlain(size: s)
        }
        let key = cacheKey(vars: vars, size: s)
        if let cached = _cache[key] { touchCacheEntry(key); return cached }

        let desc = CTFontDescriptorCreateWithAttributes([
            kCTFontNameAttribute: fontName as CFString,
            kCTFontVariationAttribute: vars as CFDictionary
        ] as CFDictionary)
        let font = CTFontCreateWithFontDescriptor(desc, s, nil)
        _cache[key] = font
        noteCacheInsertion(key)
        return font
    }

    /// Produces the drive signal for a given signal index, t ∈ [0,1].
    /// Fixed, font-agnostic signal palette (I20).
    static func driveSignal(axisIndex i: Int, p: CGFloat, t_audio: Double) -> Double {
        let vb = VariationBroadcaster.shared
        switch i {
        case 0: return t_audio                                          // audio + proximity
        case 1: return Double(vb.curve(p, power: 2.5))                 // soft proximity
        case 2: return 1.0 - Double(vb.curve(p, power: 1.0))          // inverse proximity
        case 3: return Double(vb.curve(p, power: 3.0))                 // hard proximity
        case 4: return vb.smoothAudio                                   // raw audio
        default: return Double(vb.curve(p, power: 1.5 + Double(i) * 0.5))
        }
    }

    /// Builds a CTFont by driving every axis in axisMapping.
    /// Cache-first: the quantized key check runs before any CoreText call.
    static func ctDriven(p: CGFloat, t_audio: Double, size sz: CGFloat? = nil) -> CTFont {
        let s = sz ?? pointSize
        guard !_axisRanges.isEmpty, !axisMapping.isEmpty else {
            return ctPlain(size: s)
        }
        let vars = buildVars(for: axisMapping) { signalIndex in
            driveSignal(axisIndex: signalIndex, p: p, t_audio: t_audio)
        }
        let key = cacheKey(vars: vars, size: s)
        if let cached = _cache[key] { touchCacheEntry(key); return cached }

        let desc = CTFontDescriptorCreateWithAttributes([
            kCTFontNameAttribute: fontName as CFString,
            kCTFontVariationAttribute: vars as CFDictionary
        ] as CFDictionary)
        let font = CTFontCreateWithFontDescriptor(desc, s, nil)
        _cache[key] = font
        noteCacheInsertion(key)
        return font
    }

    /// Builds an NSFont by driving every axis.
    /// Cache-first — see ctDriven above for the same treatment on the CTFont side.
    static func nsDriven(p: CGFloat, t_audio: Double, size sz: CGFloat? = nil) -> NSFont {
        let s = sz ?? pointSize
        guard !_axisRanges.isEmpty, !axisMapping.isEmpty else {
            return nsBase(size: s)
        }
        let vars = buildVars(for: axisMapping) { signalIndex in
            driveSignal(axisIndex: signalIndex, p: p, t_audio: t_audio)
        }
        let key = cacheKey(vars: vars, size: s)
        if let cached = _nsCache[key] { touchCacheEntry(key); return cached }

        let base = nsBase(size: s)
        let desc = base.fontDescriptor.addingAttributes([
            .variation: vars
        ])
        let font = NSFont(descriptor: desc, size: s) ?? base
        _nsCache[key] = font
        noteCacheInsertion(key)
        return font
    }

    // MARK: - Private helpers

    /// I20: writes wght/SIZE/ROTA values to axisMapping[0/1/2]'s tag sets;
    /// temporary bridge for ct(wght:SIZE:ROTA:)/ns(wght:SIZE:ROTA:), values
    /// arrive pre-scaled so reverse does not apply here.
    private static func buildVarsBridge(wght: Double?, SIZE: Double?, ROTA: Double?) -> [Int: Double] {
        var vars: [Int: Double] = [:]
        if let w = wght {
            for tag in axisMapping[0] ?? [] {
                vars[tag] = clamp(tag: tag, value: w)
            }
        }
        if let s = SIZE {
            for tag in axisMapping[1] ?? [] {
                vars[tag] = clamp(tag: tag, value: s)
            }
        }
        if let r = ROTA {
            for tag in axisMapping[2] ?? [] {
                vars[tag] = clamp(tag: tag, value: r)
            }
        }
        return vars
    }

    /// Discovers a variable font's axes via CTFontDescriptor.
    private static func discoverAxes(url: URL) -> [Int: (min: Double, max: Double, def: Double)] {
        guard let descs = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor],
              let desc  = descs.first else {
            print("[PhotonFont] discoverAxes: descriptor unavailable - \(url.lastPathComponent)")
            return [:]
        }
        let font = CTFontCreateWithFontDescriptor(desc, 12, nil)
        guard let axes = CTFontCopyVariationAxes(font) as? [[String: Any]] else {
            return [:]
        }
        var result: [Int: (Double, Double, Double)] = [:]
        for axis in axes {
            guard let tag = axis[kCTFontVariationAxisIdentifierKey as String] as? Int,
                  let min = axis[kCTFontVariationAxisMinimumValueKey as String] as? Double,
                  let max = axis[kCTFontVariationAxisMaximumValueKey as String] as? Double,
                  let def = axis[kCTFontVariationAxisDefaultValueKey as String] as? Double
            else { continue }
            result[tag] = (min, max, def)
            print("[PhotonFont] Axis: \(fourCC(tag)) tag=\(tag) min=\(min) max=\(max) def=\(def) range=\(max-min)")
        }
        return result
    }

    /// Temporary woff/woff2 → OTF/TTF conversion.
    private static func convertWOFF(_ url: URL) -> URL? {
        let ext = url.pathExtension.lowercased()
        _ = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent(url.deletingPathExtension().lastPathComponent + ".otf")

        if ext == "woff2" {
            var err: Unmanaged<CFError>?
            let ok = CTFontManagerRegisterFontsForURL(url as CFURL, .process, &err)
            if ok {
                CTFontManagerUnregisterFontsForURL(url as CFURL, .process, nil)
                return url
            }
            print("[PhotonFont] woff2 conversion needed - macOS does not support it natively")
            return nil
        }

        guard let data = try? Data(contentsOf: url), data.count > 48 else { return nil }
        var err2: Unmanaged<CFError>?
        let ok2 = CTFontManagerRegisterFontsForURL(url as CFURL, .process, &err2)
        if ok2 {
            CTFontManagerUnregisterFontsForURL(url as CFURL, .process, nil)
            return url
        }
        print("[PhotonFont] woff conversion failed")
        return nil
    }

    static func fourCC(_ tag: Int) -> String {
        let b0 = Character(UnicodeScalar((tag >> 24) & 0xFF)!)
        let b1 = Character(UnicodeScalar((tag >> 16) & 0xFF)!)
        let b2 = Character(UnicodeScalar((tag >>  8) & 0xFF)!)
        let b3 = Character(UnicodeScalar( tag        & 0xFF)!)
        return String([b0, b1, b2, b3])
    }
}

// ================================================================
//  LayoutEngine — forces a full UI re-layout whenever the font changes
// ================================================================
final class LayoutEngine {
    static let shared = LayoutEngine()
    private init() {}

    private var observers: [(liveness: WeakBox?, block: () -> Void)] = []

    func addObserver(weakLifetime: AnyObject? = nil, _ block: @escaping () -> Void) {
        observers.append((weakLifetime.map(WeakBox.init), block))
    }

    private var notifying=false
    func notifyFontChanged(immediate:Bool=false) {
        if immediate {
            dispatchPrecondition(condition:.onQueue(.main))
            guard !notifying else {return}
            notifying=true;defer {notifying=false}
            observers.removeAll {$0.liveness?.isAlive == false}
            let callbacks=observers.map {$0.block}
            callbacks.forEach {$0()}
        } else {
            DispatchQueue.main.async { [weak self] in self?.notifyFontChanged(immediate:true) }
        }
    }
}

// ================================================================
//  Double / CGFloat helpers
// ================================================================
extension Double {
    func clamped(_ lo: Double, _ hi: Double) -> Double { Swift.max(lo, Swift.min(hi, self)) }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        Swift.max(range.lowerBound, Swift.min(range.upperBound, self))
    }
}

import QuartzCore

extension CATextLayer {
    /// Assigns foregroundColor only when it differs. CATextLayer redisplays on every assignment, even an equal
    /// colour, and the broadcaster tick assigns the same colour per row. Output is identical; only the no-op redisplay is skipped.
    func setForegroundIfChanged(_ color: CGColor) {
        if let cur = foregroundColor, CFEqual(cur, color) { return }
        foregroundColor = color
    }
}

// MARK: - VariationBroadcaster.swift

// ================================================================
//  VariationBroadcaster.swift - mouse/audio axis signal source + helpers
//  Owns: AudioNormalizer (AGC), 60fps tick, smoothAudio, listener fan-out,
//  DriveProfile, applyVariation helpers
//  Answers: I4 I8 I9 I10 I15 · TRAP-05
//  Contract: listeners read smoothAudio via audioBlend(proxCurve), never
//  SCE.currentAudioLevel directly (I9)
// ================================================================

// ================================================================
//  AudioNormalizer - mean-centered AGC, single source for audio->axis
//  normalization. Returns shaped [0,1]; caller applies its own smoother.
// ================================================================

struct AudioNormalizer {

    // ── USER-TUNABLE ─────────────────────────────────────────────
    // I10: never hardcode these values anywhere else; retune only here.
    static let meanTau:            Double = 4.0    // s - long-term mean tracker (scene change settles ~4-8s)
    static let peakAttackTau:      Double = 0.005  // s - peak grab on loud transients
    static let peakDecayTau:       Double = 3.0    // s - peak release after loud passage
    static let varianceTau:        Double = 2.0    // s - E[(level-mean)^2] tracker; faster than mean so it
                                                   // adapts to scenes without chasing beats
    static let gamma:              Double = 0.70   // pow() shaping; lifts quiet passages
    static let volumeSensitivity:  Double = 0.20   // 0-1 blend invariant vs raw level - I10 range 0.10-0.50
    static let attackTau:          Double = 0.018  // s - smoother attack (snappy on beats) - I10
    static let releaseTau:         Double = 0.140  // s - smoother release (organic decay) - I10

    // ── SV axis band - full-range t-space [0,1] ──────────────────
    // Band within the full axis range the SV wght pipeline uses, derived
    // from the original hardcoded [300,700] wght against the default font
    // (min=100, max=900): (300-100)/800 = 0.25, (700-100)/800 = 0.75.
    // Scales proportionally on custom fonts; no axis values hardcoded.
    static let svAxisLow:  Double = 0.20   // shaped=0 -> quiet/thin end
    static let svAxisHigh: Double = 0.82   // shaped=1 -> loud/bold end

    // ── Per-instance smooth state (SV axis-space smoother) ──────
    private var _smoothAxis: Double = Self.svAxisLow

    /// Shaped [0,1] -> axis-space smooth -> tFull [0,1] for
    /// PhotonFont.buildSVVars(signal0T:). TRAP-05: the smoother runs in
    /// axis-space, never t-space (t-space compresses dynamics).
    mutating func smoothForAxis(level: Double, dt: Double) -> Double {
        guard let shaped = acceptedSample(level: level, dt: dt) else {
            return (_smoothAxis - Self.svAxisLow) / (Self.svAxisHigh - Self.svAxisLow)
        }
        let raw    = Self.svAxisLow + shaped * (Self.svAxisHigh - Self.svAxisLow)

        let tau   = raw > _smoothAxis ? Self.attackTau : Self.releaseTau
        let alpha = 1.0 - exp(-dt / tau)
        _smoothAxis += alpha * (raw - _smoothAxis)

        return (_smoothAxis - Self.svAxisLow) / (Self.svAxisHigh - Self.svAxisLow)
    }

    // ── State (per-instance) ─────────────────────────────────────
    private var agcMean:     Double = 0.5
    private var agcPeak:     Double = 0.01
    private var agcVariance: Double = 0.04   // initial stdDev ~0.2, avoids zero-div at startup

    /// Feed one raw audio sample, get back shaped [0,1].
    /// dt = elapsed seconds since last call (clamped externally to 0.1s max).
    // The last accepted shaped sample is the hold value for invalid input.
    private var lastShaped: Double = 0

    /// Feed one sample transactionally. A rejected sample changes no state.
    private mutating func acceptedSample(level: Double, dt: Double) -> Double? {
        guard level.isFinite, dt.isFinite, dt >= 0 else { return nil }
        let meanAlpha = 1.0 - exp(-dt / Self.meanTau)
        var nextMean = agcMean + meanAlpha * (level - agcMean)
        nextMean = max(0.01, nextMean)

        let peakTau = level > agcPeak ? Self.peakAttackTau : Self.peakDecayTau
        let peakAlpha = 1.0 - exp(-dt / peakTau)
        var nextPeak = agcPeak + peakAlpha * (max(level, 0.01) - agcPeak)
        nextPeak = max(nextPeak, 0.01)

        let varAlpha = 1.0 - exp(-dt / Self.varianceTau)
        let diff = level - nextMean
        let square = diff * diff
        let nextVariance = agcVariance + varAlpha * (square - agcVariance)
        guard nextMean.isFinite, nextPeak.isFinite, square.isFinite,
              nextVariance.isFinite, nextVariance >= 0 else { return nil }
        let stdDev = max(sqrt(nextVariance), 0.01)
        let stdDevNorm = max(0.0, min(1.0, 0.5 + diff / (stdDev * 3.0)))
        let blended = stdDevNorm * (1.0 - Self.volumeSensitivity)
                    + level * Self.volumeSensitivity
        let shaped = blended > 0 ? pow(blended, Self.gamma) : 0.0
        // This helper's delivered contract is shaped [0,1]. Refuse invalid
        // derived values instead of clamping and contaminating future state.
        guard shaped.isFinite, shaped >= 0, shaped <= 1 else { return nil }
        agcMean = nextMean
        agcPeak = nextPeak
        agcVariance = nextVariance
        lastShaped = shaped
        return shaped
    }

    /// Feed one raw audio sample, or hold the last accepted shaped value.
    mutating func tick(level: Double, dt: Double) -> Double {
        acceptedSample(level: level, dt: dt) ?? lastShaped
    }
}

// ================================================================
//  VariationBroadcaster - 60fps mouse/audio fan-out to axis listeners
// ================================================================

/// Weak liveness probe for opt-in listener pruning; independent of the
/// closure's own [weak self] capture.
final class WeakBox {
    weak var value: AnyObject?
    init(_ value: AnyObject) { self.value = value }
    var isAlive: Bool { value != nil }
}

final class VariationBroadcaster {
    static let shared = VariationBroadcaster()
    private init() {}

    private(set) var mouseWindowPt: CGPoint = CGPoint(x: -9999, y: -9999)

    // MARK: - State

    // liveness is opt-in: entries without one are never pruned and rely on
    // their own [weak self] guard becoming a no-op.
    private var listeners: [(token: UUID, block: () -> Void, liveness: WeakBox?, site: String)] = []
    private var updateTimer: Timer?
    private var fanoutGovernor = FanoutGovernor()
    private var audioFanoutCoalescer = AudioFanoutCoalescer()
    /// Listeners of NSView lifetimes that were skipped because their view is not effectively visible (output invisible).
    /// They re-run as soon as the view is visible again (sweep in the timer, 4 Hz), so a shown view never keeps a stale font.
    private var skippedHidden = Set<UUID>()
    private var siteRuns: [String: Int] = [:]
    private(set) var hiddenSkips = 0
    private var callbackPhase = "idle"
    private var callbackEnteredAt: Double = 0
    private var callbackCompletedAt: Double = 0
    private var listenerInFlight: UUID?
    private var listenerEnteredAt: Double = 0
    private var notifyDepth = 0
    private var listenerSite = "none"
    private var openPath = "launch"

    func noteOpenPath(_ path: String) {
        guard Thread.isMainThread else {
            DispatchQueue.main.async { [weak self] in self?.noteOpenPath(path) }
            return
        }
        openPath = path
        print("[VB][open] path=\(path) \(clockStatus())")
    }

    /// Independent main-queue status: does not reset any clock or capture.
    func clockStatus() -> String {
        dispatchPrecondition(condition: .onQueue(.main))
        let now = CACurrentMediaTime()
        let mode = RunLoop.main.currentMode?.rawValue ?? "none"
        return "source=NSTimer openPath=\(openPath) listenerSite=\(listenerSite) valid=\(updateTimer?.isValid ?? false) fireIn=\(updateTimer?.fireDate.timeIntervalSinceNow ?? -1) mode=\(mode) phase=\(callbackPhase) enteredAge=\(callbackEnteredAt > 0 ? now - callbackEnteredAt : -1) completedAge=\(callbackCompletedAt > 0 ? now - callbackCompletedAt : -1) listener=\(listenerInFlight?.uuidString ?? "none") listenerAge=\(listenerEnteredAt > 0 ? now - listenerEnteredAt : -1) depth=\(notifyDepth) ticks=\(diagnosticTicks) fanouts=\(diagnosticFanouts)"
    }

    private var cleanupCounter = 0
    private var diagnosticTicks: UInt64 = 0
    private var diagnosticFanouts: UInt64 = 0
    private var diagnosticLastReport: Double = 0
    private var diagnosticRawMin: Double = 1
    private var diagnosticRawMax: Double = 0
    private var diagnosticFanoutWindowMS: Double = 0
    private var diagnosticFanoutMaxMS: Double = 0
    private var diagnosticFanoutSamples: Int = 0

    // ── No-op tick suppression ───────────────────────────────────
    // Pointer movement fans out immediately; audio-only movement fans out only
    // when it crosses PhotonFont's quantized cache bucket, coalesced off the
    // video-frame cadence by AudioFanoutCoalescer.
    private var lastNotifiedMouseWindowPt: CGPoint = CGPoint(x: -9999, y: -9999)
    private static let NoOpMouseThreshold: CGFloat = 0.5   // points - below visible change

    // ── Listener pruning ─────────────────────────────────────────
    // Tokenless listeners outlive their owners as no-ops; periodic
    // compaction removes only entries that opted in via weakLifetime.
    private static let CleanupIntervalTicks = 300  // ~5s at 60fps

    // MARK: - Smoothed audio (UI envelope)

    // Pipeline: AudioNormalizer.tick() -> shaped [0,1] -> asymmetric exp
    // smoother -> smoothAudio [0,1].
    // I9: all UI listeners read smoothAudio (via audioBlend); never read
    // SCE.currentAudioLevel directly.
    private(set) var smoothAudio: Double = 0.0
    private(set) var perceptualAudio: Double = 0.0   // shaped [0,1], pre-smoother
    private var smoothAudioLastTime: Double = 0
    // audio share of wght when the mouse is absent - I8
    static let audioWeight: Double = 0.85

    private var normalizer = AudioNormalizer()

    // MARK: - Updates

    func startUpdates() {
        // I15: never start a second timer loop.
        guard Thread.isMainThread else {
            DispatchQueue.main.async { [weak self] in self?.startUpdates() }
            return
        }
        guard updateTimer == nil else { return }
        MainLoopLoad.shared.start()
        print("[VB][next] start main=\(Thread.isMainThread) listeners=\(listeners.count)")
        // 16ms Timer ≈ 60fps. Simple, main-thread-safe, no CVDisplayLink jitter.
        lastActivityAt = CACurrentMediaTime()
        scheduleTimer(interval: 1.0 / 60.0)
    }

    private func scheduleTimer(interval: CFTimeInterval) {
        updateTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            guard let self else { return }
            MainThreadDiag.count("wake.vb")
            MainThreadDiag.time("vb.tick") { self.tick() }
        }
        RunLoop.main.add(updateTimer!, forMode: .common)
    }

    // ── Adaptive cadence (owner 2026-12-08, 95 C report) ──────────────────
    // Driven outputs are functions of mouse + audio, so with neither input
    // moving the fan-out gate already suppresses every notify and the frames
    // rendered are identical; only the 60 Hz wakeups remain. Idle for
    // IdleAfter seconds drops the timer to a 4 Hz watchdog (audio-onset
    // detection + the hidden-listener sweep keep working); the first input
    // change restores 60 Hz - mouse instantly via update(windowPt:), audio
    // within one watchdog tick.
    private static let IdleAfter: CFTimeInterval = 2.0
    private static let WatchdogInterval: CFTimeInterval = 0.25
    private var lastActivityAt: CFTimeInterval = 0
    private var watchdogMode = false

    private func applyCadence(now: CFTimeInterval) {
        let idle = now - lastActivityAt >= Self.IdleAfter
        if idle == watchdogMode { return }
        watchdogMode = idle
        updateTimer?.invalidate(); updateTimer = nil
        scheduleTimer(interval: idle ? Self.WatchdogInterval : 1.0 / 60.0)
    }

    /// One broadcaster tick: audio smoothing, diagnostics, fan-out gating.
    private func tick() {
            self.callbackEnteredAt = CACurrentMediaTime()
            self.callbackPhase = "audio"
            defer {
                self.callbackPhase = "idle"
                self.callbackCompletedAt = CACurrentMediaTime()
            }
            self.tickAudio()
            self.diagnosticTicks &+= 1
            let raw = Double(ScreenCaptureEngine.shared.currentAudioLevel)
            self.diagnosticRawMin = min(self.diagnosticRawMin, raw)
            self.diagnosticRawMax = max(self.diagnosticRawMax, raw)
            let now = CACurrentMediaTime()
            if self.diagnosticTicks == 1 || now - self.diagnosticLastReport >= 10 {
                let fanoutAvgMS = self.diagnosticFanoutSamples > 0 ? self.diagnosticFanoutWindowMS / Double(self.diagnosticFanoutSamples) : 0
                print("[VB][next] tick=\(self.diagnosticTicks) fanouts=\(self.diagnosticFanouts) listeners=\(self.listeners.count) mouse=\(self.mouseWindowPt) rawRange=\(self.diagnosticRawMin)...\(self.diagnosticRawMax) smooth=\(self.smoothAudio) fanout_ms=\(String(format: "%.2f", fanoutAvgMS))/\(String(format: "%.2f", self.diagnosticFanoutMaxMS)) audio_skips=\(self.audioFanoutCoalescer.sameBucketSkips)+\(self.audioFanoutCoalescer.coalesced) [heat] main_load=\(String(format: "%.2f", MainLoopLoad.shared.load)) proc_cpu_pct=\(String(format: "%.0f", HeatTelemetry.processCPUPercent())) governed=\(self.fanoutGovernor.governed) governor=\(HeatTelemetry.governorEnabled ? "on" : "off") hidden_skips=\(self.hiddenSkips) top_sites_10s=[\(self.heatSiteSummary())] font_changed_over_same_10s=[\(HeatTelemetry.fontSiteSummary())] mpv_cpu_pct=\(HeatTelemetry.mpvCPUPercent()) vision_frames=\(HeatTelemetry.visionFrames) energy_nj=\(HeatPower.energyNJ()) gpu_util_pct=\(HeatPower.gpuUtilPct())")
                self.diagnosticLastReport = now
                self.diagnosticRawMin = raw
                self.diagnosticRawMax = raw
                self.diagnosticFanoutWindowMS = 0
                self.diagnosticFanoutMaxMS = 0
                self.diagnosticFanoutSamples = 0
            }

            let dx = self.mouseWindowPt.x - self.lastNotifiedMouseWindowPt.x
            let dy = self.mouseWindowPt.y - self.lastNotifiedMouseWindowPt.y
            let mouseMoved = (dx * dx + dy * dy) > (Self.NoOpMouseThreshold * Self.NoOpMouseThreshold)
            let audioBucketChanged = self.audioFanoutCoalescer.hasBucketChange(self.smoothAudio)

            if mouseMoved || audioBucketChanged || raw > 1e-4 || self.smoothAudio > 1e-3 { self.lastActivityAt = now }
            self.applyCadence(now: now)
            if !self.skippedHidden.isEmpty, self.diagnosticTicks % (self.watchdogMode ? 1 : 15) == 0 { self.runResumedListeners() }
            guard mouseMoved || audioBucketChanged else { return }
            if HeatTelemetry.governorEnabled,
               !self.fanoutGovernor.allow(now: now, audioOnly: !mouseMoved, load: MainLoopLoad.shared.load) { return }
            if mouseMoved {
                self.audioFanoutCoalescer.noteFanout(now: now, smoothAudio: self.smoothAudio)
            } else {
                guard self.audioFanoutCoalescer.allow(now: now, smoothAudio: self.smoothAudio) else { return }
            }

            self.lastNotifiedMouseWindowPt = self.mouseWindowPt
            let fanoutBegan = CACurrentMediaTime()
            self.notifyListeners()
            let fanoutMS = (CACurrentMediaTime() - fanoutBegan) * 1000
            self.diagnosticFanoutWindowMS += fanoutMS
            self.diagnosticFanoutMaxMS = max(self.diagnosticFanoutMaxMS, fanoutMS)
            self.diagnosticFanoutSamples += 1
    }

    /// Re-run listeners skipped while hidden once their view is visible again (same block a fan-out would have run).
    private func runResumedListeners() {
        for entry in listeners where skippedHidden.contains(entry.token) {
            guard let view = entry.liveness?.value as? NSView, view.isEffectivelyVisible else { continue }
            skippedHidden.remove(entry.token); siteRuns[entry.site, default: 0] += 1
            entry.block()
        }
    }

    func heatSiteSummary() -> String {
        let top = siteRuns.sorted { $0.value > $1.value }.prefix(4).map { "\($0.key.split(separator: "/").last ?? "")=\($0.value)" }
        siteRuns.removeAll(keepingCapacity: true)
        return top.joined(separator: ",")
    }

    func stopUpdates() {
        updateTimer?.invalidate()
        updateTimer = nil
    }

    /// Force one listener fan-out regardless of the no-op suppression.
    /// PhotonFont calls this after a face change so listeners re-apply
    /// driven fonts built from the new face without waiting for mouse or
    /// audio motion. Main-thread only: listeners touch views.
    func poke() {
        dispatchPrecondition(condition: .onQueue(.main))
        lastNotifiedMouseWindowPt = mouseWindowPt
        audioFanoutCoalescer.noteFanout(now: CACurrentMediaTime(), smoothAudio: smoothAudio)
        notifyListeners()
    }

    private func tickAudio() {
        let now = CACurrentMediaTime()
        let dt  = smoothAudioLastTime > 0 ? min(now - smoothAudioLastTime, 0.1) : (1.0 / 60.0)
        smoothAudioLastTime = now
        let rawLevel = Double(ScreenCaptureEngine.shared.currentAudioLevel)

        perceptualAudio = normalizer.tick(level: rawLevel, dt: dt)

        let tau   = perceptualAudio > smoothAudio ? AudioNormalizer.attackTau : AudioNormalizer.releaseTau
        let alpha = 1.0 - exp(-dt / tau)
        smoothAudio += alpha * (perceptualAudio - smoothAudio)
    }

    func update(windowPt: CGPoint) {
        mouseWindowPt = windowPt
        if Thread.isMainThread {
            lastActivityAt = CACurrentMediaTime()
            if watchdogMode { applyCadence(now: lastActivityAt) }
        }
    }

    // I4: no pendingUpdate guard here - fires on every qualifying tick.
    private func notifyListeners() {
        CATransaction.begin(); CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        diagnosticFanouts &+= 1
        let previousPhase = callbackPhase
        let previousListener = listenerInFlight
        let previousListenerAt = listenerEnteredAt
        let previousSite = listenerSite
        notifyDepth += 1
        defer {
            notifyDepth -= 1
            callbackPhase = previousPhase
            listenerInFlight = previousListener
            listenerEnteredAt = previousListenerAt
            listenerSite = previousSite
        }
        let snapshot = listeners
        for entry in snapshot {
            callbackPhase = "listener"
            listenerInFlight = entry.token
            listenerSite = entry.site
            listenerEnteredAt = CACurrentMediaTime()
            if let view = entry.liveness?.value as? NSView, !view.isEffectivelyVisible {
                skippedHidden.insert(entry.token); hiddenSkips &+= 1; continue
            }
            skippedHidden.remove(entry.token)
            siteRuns[entry.site, default: 0] += 1
            MainThreadDiag.time(entry.site) { entry.block() }
        }

        cleanupCounter += 1
        guard cleanupCounter >= Self.CleanupIntervalTicks else { return }
        cleanupCounter = 0
        listeners.removeAll { entry in
            guard let liveness = entry.liveness else { return false }
            return !liveness.isAlive
        }
        if !skippedHidden.isEmpty { skippedHidden.formIntersection(listeners.map { $0.token }) }
    }


    /// weakLifetime defaults to nil; passing `weakLifetime: self` makes the
    /// entry eligible for pruning once `self` deallocates.
    @discardableResult
    func addListener(weakLifetime: AnyObject? = nil,
                     file: String = #fileID, line: Int = #line,
                     _ block: @escaping () -> Void) -> UUID {
        let token = UUID()
        let liveness = weakLifetime.map { WeakBox($0) }
        listeners.append((token: token, block: block, liveness: liveness, site: "\(file):\(line)"))
        return token
    }

    func removeListener(_ token: UUID) {
        listeners.removeAll { $0.token == token }
    }

    // MARK: - Proximity helpers

    /// Distance to a view's center point, in window coordinates.
    func distance(to view: NSView) -> CGFloat {
        guard let win = view.window else { return 9999 }
        let center = view.convert(NSPoint(x: view.bounds.midX, y: view.bounds.midY), to: win.contentView)
        let dx = mouseWindowPt.x - center.x
        let dy = mouseWindowPt.y - center.y
        return sqrt(dx*dx + dy*dy)
    }

    func proximity(to view: NSView, radius: CGFloat) -> CGFloat {
        let d = distance(to: view)
        return max(0, min(1, 1.0 - d / radius))
    }

    /// 0.0 (far) -> 1.0 (on it).
    /// WHY: edge distance, not center distance - a wide row would read "far"
    /// at its own ends and dim too early. dx is 0 inside the row's X-range,
    /// so proximity stays uniform along the row (per-word split is out of scope).
    func proximity(to layer: CALayer, in parentView: NSView?, radius: CGFloat) -> CGFloat {
        guard let win = parentView?.window else { return 0 }
        let layerFrameInWindow = parentView!.convert(layer.frame, to: win.contentView)
        let dx = max(layerFrameInWindow.minX - mouseWindowPt.x, 0,
                      mouseWindowPt.x - layerFrameInWindow.maxX)
        let dy = max(layerFrameInWindow.minY - mouseWindowPt.y, 0,
                      mouseWindowPt.y - layerFrameInWindow.maxY)
        let d = sqrt(dx*dx + dy*dy)
        return max(0, min(1, 1.0 - d / radius))
    }

    func curve(_ t: CGFloat, power: Double = 2.0) -> CGFloat {
        CGFloat(pow(Double(t), power))
    }

    /// Additive blend: proximity + audio, each can independently drive full range.
    /// result = clamp(proxCurve + smoothAudio * audioWeight, 0, 1)
    /// When mouse is absent (proxCurve=0): audio alone pushes up to audioWeight.
    /// When mouse is close (proxCurve=1): audio adds on top, always reaches 1.
    /// wght = base + range * audioBlend(proxCurve)
    /// I8: wraps proxCurve only - SIZE/ROTA never touch audio.
    func audioBlend(_ proxCurve: CGFloat) -> CGFloat {
        let audio = CGFloat(smoothAudio * Self.audioWeight)
        return min(1.0, proxCurve + audio)
    }

    // MARK: - Axis availability

    // No variable font -> applyVariation calls are silently ignored.
    var isVariable: Bool {
        PhotonFont._axisRanges.count > 0
    }
}

// ================================================================
//  DriveProfile - per-element-type proximity/audio behavior
//  Listeners define the profile once; font/axis changes never touch it.
// ================================================================
enum DriveProfile {
    case button          // TrafficTextBtn, VolumeSliderBtn
    case title           // SpineUI title, MusicPanel header
    case row             // list rows
    case osd             // OSD layers
    case panel           // ArchiveBrowser, FileBrowser panel
    case logo            // MenuActions about panel
    case layered(Int)    // SidebarUI TimecodeLabel layers, by index
    case custom(radius: CGFloat, power: Double, vertical: Bool)

    var radius: CGFloat {
        switch self {
        case .button:              return 200
        case .title:               return 200
        case .row:                 return 140
        case .osd:                 return 800
        case .panel:               return 300
        case .logo:                return 400
        case .layered(let i):      return [280, 220, 160, 120][safe: i] ?? 120
        case .custom(let r, _, _): return r
        }
    }

    var power: Double {
        switch self {
        case .button:              return 2.0
        case .title:               return 1.8
        case .row:                 return 2.0
        case .osd:                 return 2.0
        case .panel:               return 2.0
        case .logo:                return 2.0
        case .layered:             return 2.0
        case .custom(_, let p, _): return p
        }
    }

    var vertical: Bool {
        switch self {
        case .row:                    return true
        case .custom(_, _, let v):    return v
        default:                      return false
        }
    }
}

// ================================================================
//  VariationBroadcaster - DriveProfile proximity helper
// ================================================================
extension VariationBroadcaster {
    func proximity(to view: NSView, profile: DriveProfile) -> CGFloat {
        if profile.vertical {
            guard let win = view.window else { return 0 }
            let center = view.convert(NSPoint(x: 0, y: view.bounds.midY), to: win.contentView)
            let dy = abs(mouseWindowPt.y - center.y)
            return max(0, min(1, 1.0 - dy / profile.radius))
        }
        return proximity(to: view, radius: profile.radius)
    }
}

// ================================================================
//  PhotonFont - ctDriven / nsDriven view convenience overloads
// ================================================================
extension PhotonFont {
    static func ctDriven(view: NSView, profile: DriveProfile, size sz: CGFloat? = nil) -> CTFont {
        let vb   = VariationBroadcaster.shared
        let p    = vb.proximity(to: view, profile: profile)
        let curv = vb.curve(p, power: profile.power)
        let t_audio = Double(vb.audioBlend(curv))
        return ctDriven(p: p, t_audio: t_audio, size: sz)
    }

    static func chromeCtDriven(view: NSView, profile: DriveProfile, size sz: CGFloat? = nil) -> CTFont {
        let vb   = VariationBroadcaster.shared
        let p    = vb.proximity(to: view, profile: profile)
        let curv = vb.curve(p, power: profile.power)
        let t_audio = Double(vb.audioBlend(curv))
        return chromeCtDriven(p: p, t_audio: t_audio, size: sz)
    }

    static func nsDriven(view: NSView, profile: DriveProfile, size sz: CGFloat? = nil) -> NSFont {
        let vb   = VariationBroadcaster.shared
        let p    = vb.proximity(to: view, profile: profile)
        let curv = vb.curve(p, power: profile.power)
        let t_audio = Double(vb.audioBlend(curv))
        return nsDriven(p: p, t_audio: t_audio, size: sz)
    }

    static func chromeNsDriven(view: NSView, profile: DriveProfile, size sz: CGFloat? = nil) -> NSFont {
        let vb   = VariationBroadcaster.shared
        let p    = vb.proximity(to: view, profile: profile)
        let curv = vb.curve(p, power: profile.power)
        let t_audio = Double(vb.audioBlend(curv))
        return chromeNsDriven(p: p, t_audio: t_audio, size: sz)
    }
}

// ================================================================
//  VariationTarget protocol
// ================================================================
protocol VariationTarget: AnyObject {
    func applyVariation(proximity p: CGFloat)
}

// ================================================================
//  CATextLayer extension
// ================================================================
extension CATextLayer {
    func applyVariation(wght: Double? = nil, SIZE: Double? = nil, ROTA: Double? = nil) {
        guard VariationBroadcaster.shared.isVariable else { return }
        let newFont = PhotonFont.ct(size: CGFloat(self.fontSize), wght: wght, SIZE: SIZE, ROTA: ROTA)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        self.font = newFont
        CATransaction.commit()
    }
}

// ================================================================
//  NSTextField extension
// ================================================================
extension NSTextField {
    func applyVariation(wght: Double? = nil, SIZE: Double? = nil, ROTA: Double? = nil) {
        guard VariationBroadcaster.shared.isVariable else { return }
        let s = self.font?.pointSize ?? PhotonFont.chromeSize
        self.font = PhotonFont.ns(size: s, wght: wght, SIZE: SIZE, ROTA: ROTA)
    }
}

// ================================================================
//  NSView.isEffectivelyVisible
//  WHY: PPController.wakeUI() fades containers via animator().alphaValue
//  and never sets isHidden, so neither isHiddenOrHasHiddenAncestor nor a
//  view's own alpha detects it - walk the chain checking both. Skips
//  window.isVisible on purpose: unused elsewhere here, unverified under occlusion.
// ================================================================
extension NSView {
    var isEffectivelyVisible: Bool {
        guard let window = self.window, window.alphaValue > 0.01 else { return false }
        var v: NSView? = self
        while let view = v {
            if view.isHidden || view.alphaValue <= 0.01 { return false }
            v = view.superview
        }
        return true
    }
}

// MARK: - AdaptiveColor.swift

// ================================================================
//  AdaptiveColor.swift - adaptive color application for the overlay panels
//  Owns: smooth 1.2s color fades onto SpineUI, SidebarUI,
//  MusicPanel; ScreenCaptureEngine element registration (PPController ext)
// ================================================================

// MARK: - Smooth color application helpers

private func applySmooth(to layer: CALayer?, color: NSColor, duration: TimeInterval = 1.2) {
    guard let layer = layer as? CATextLayer else { return }
    let newColor = color.cgColor
    if let current = layer.foregroundColor,
       current == newColor { return }
    let anim = CABasicAnimation(keyPath: "foregroundColor")
    // Start from what is on screen: the model value is already the previous target, so
    // retargeting a running fade would jump to it first.
    anim.fromValue = layer.presentation()?.foregroundColor ?? layer.foregroundColor
    anim.toValue   = color.cgColor
    anim.duration  = duration
    anim.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
    anim.fillMode  = .forwards
    anim.isRemovedOnCompletion = false
    layer.add(anim, forKey: "foregroundColor")
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    layer.foregroundColor = color.cgColor
    CATransaction.commit()
}

private func applySmoothToSublayers(of layer: CALayer?, color: NSColor) {
    guard let layer = layer else { return }
    applySmooth(to: layer, color: color)
    layer.sublayers?.forEach { applySmoothToSublayers(of: $0, color: color) }
}

private func applySmoothToSubviews(of view: NSView, color: NSColor) {
    for sub in view.subviews {
        if let label = sub as? NSTextField {
            let alpha = label.textColor?.alphaComponent ?? 1
            if label.textColor != color.withAlphaComponent(alpha) {
                NSAnimationContext.runAnimationGroup { ctx in
                    ctx.duration = 1.2
                    ctx.allowsImplicitAnimation = true
                    label.animator().textColor = color.withAlphaComponent(alpha)
                }
            }
        }
        applySmoothToSubviews(of: sub, color: color)
    }
}

// MARK: - SpineUI extension

extension SpineUI {
    func applyAdaptiveColor(_ color: NSColor) {
        applySmoothToSublayers(of: layer, color: color)
        applySmoothToSubviews(of: self, color: color)
    }
}

// MARK: - SidebarUI extension

extension SidebarUI {
    func applyAdaptiveColor(_ color: NSColor) {
        // WHY: no applySmoothToSublayers here - SeekBar owns its layers (thumb
        // included) via applyAdaptiveColor; recursive painting clobbers thumbColor.
        applySmoothToSubviews(of: self, color: color)
        seekBar.applyAdaptiveColor(color)
    }
}

// MARK: - PPController extension

extension PPController {
    func setupAdaptiveColor() {
        let engine = ScreenCaptureEngine.shared

        engine.registerElement(id: "spine") { [weak self] in
            guard let self = self, let win = self.window else { return nil }
            return win.convertToScreen(self.spineUI.frame)
        } callback: { [weak self] color in
            self?.spineUI.applyAdaptiveColor(color)
            if let panel = self?.musicPanel, !panel.isHidden {
                panel.applyAdaptiveColor(color)
            }
        }

        engine.registerElement(id: "sidebar") { [weak self] in
            guard let self = self, let win = self.window else { return nil }
            return win.convertToScreen(self.sidebarUI.frame)
        } callback: { [weak self] color in
            self?.sidebarUI.applyAdaptiveColor(color)
        }

        engine.registerSubtitle(id: "subtitle") { [weak self] in
            self?.subtitleView.currentTextFrame
        } callback: { [weak self] color, mode in
            self?.subtitleView.applyAdaptiveColor(color, mode: mode)
        }

    }
}

// MARK: - MusicPanel extension
extension MusicPanel {
    func applyAdaptiveColor(_ color: NSColor) {
        applyColorRecursive(self, color: color)
    }

    private func applyColorRecursive(_ view: NSView, color: NSColor) {
        for sub in view.subviews {
            if let tf = sub as? NSTextField {
                let alpha = tf.textColor?.alphaComponent ?? 1.0
                if tf.textColor != color.withAlphaComponent(alpha) {
                    NSAnimationContext.runAnimationGroup { ctx in
                        ctx.duration = 1.2
                        ctx.allowsImplicitAnimation = true
                        tf.animator().textColor = color.withAlphaComponent(alpha)
                    }
                }
            }
            applyColorRecursive(sub, color: color)
        }
        applySmoothToSublayers(of: view.layer, color: color)
    }
}

// MARK: - IconBarFit.swift

// ================================================================
//  IconBarFit - glyph-ink based icon row layout
//
//  WHY: the top bars used to place MusicBtn slots with a fixed
//  inter-FRAME pad, but every button renders a different glyph and the
//  variable font gives each character a different width, so the visual
//  gap between glyphs came out unequal (owner 13:35: the random button
//  sat too close to search). These helpers lay buttons out so the gap
//  between glyph INK edges is constant, computed from each button's
//  measured ink width - no stretched type, no global rescale.
//
//  WHY hover: MusicBtn grows its frame for the typewriter hover title.
//  Trailing buttons keep their right edge pinned so the resting glyph
//  never moves; leading (back-style) buttons expand left to right with
//  their origin pinned, so the glyph does not shift either.
//
//  Contract for callers: pass each button's LIVE frame width and its
//  ink measured from the string it currently renders (MusicBtn.inkWidth),
//  so a typewriter hover title re-lays the row with equal gaps at every
//  step and only the slots on the growing side move. Frames come back
//  with y = 0; offset them when the row is vertically centred.
// ================================================================
enum IconBarFit {
    /// The one ink-to-ink gap for every icon row (owner 14:07: whatever
    /// value was given, x2; owner 14:29 phonemsg-01M72KH1SNH8NJWAYKNW26SMFV:
    /// x2 the CURRENT gap, only then usable). What he last saw: 4pt in the
    /// file/music/archive bars (x2 = 8) and PhotonFont.chromePad/2 in the IPTV
    /// bar (x2 = pad). One uniform constant >= both: max(8, pad). Bar edge
    /// insets stay at their own pad; this is the gap BETWEEN buttons.
    static var standardGap: CGFloat { max(PhotonFont.chromeValue(8), PhotonFont.chromePad) }

    /// Panel chrome insets (owner 14:29, same message: a panel's distance
    /// to the spine must equal its distance to the sidebar). The spine is
    /// spineWidth = pad*2 + charW + gap wide at the left chrome edge, the
    /// sidebar sidebarWidth = twoDigitW + pad*2 at the right, so a panel
    /// placed padL from the base edge sits padL - spineWidth clear of the
    /// spine; padR below puts it the same distance clear of the sidebar.
    static func panelPadR(padL: CGFloat) -> CGFloat {
        PhotonFont.chromeValue(padL) + PhotonFont.chromeTwoDigitW - PhotonFont.chromeCharW - PhotonFont.chromeGap
    }

    /// One button's contribution: its live frame width and the measured
    /// width of the string it currently renders (its ink).
    struct Slot {
        var width: CGFloat
        var ink: CGFloat
    }

    /// Right-to-left icon row with equal gaps between glyph ink edges.
    /// Text is right-aligned in every button frame, so a button's glyph
    /// right edge is its frame maxX. Each button's maxX is placed `gap`
    /// plus the previous (right) button's ink left of that button's
    /// previous glyph; frames are returned in the order given (first =
    /// rightmost). Live ink values keep the gaps equal while a hover
    /// title grows: only slots left of the hovered button move.
    static func trailingFrames(right: CGFloat, height: CGFloat, gap: CGFloat, buttons: [Slot]) -> [CGRect] {
        guard right.isFinite, height.isFinite, height >= 0, gap.isFinite, gap >= 0,
              buttons.allSatisfy({ $0.width.isFinite && $0.width >= 0 && $0.ink.isFinite && $0.ink >= 0 }) else { return [] }
        var frames: [CGRect] = []
        frames.reserveCapacity(buttons.count)
        var prevInkLeft = right
        var first = true
        for b in buttons {
            let glyphRight = first ? right : prevInkLeft - gap
            let origin = glyphRight - b.width
            let nextInkLeft = glyphRight - b.ink
            guard glyphRight.isFinite, origin.isFinite, (origin + b.width).isFinite,
                  nextInkLeft.isFinite else { return [] }
            frames.append(CGRect(x: origin, y: 0, width: b.width, height: height))
            prevInkLeft = nextInkLeft
            first = false
        }
        return frames
    }

    /// Left-to-right icon row with equal gaps between glyph ink edges.
    /// Text is left-aligned in every button frame, so a button's glyph
    /// left edge is its frame minX. The first button starts exactly at
    /// `left` - the file browser uses this to start the back glyph
    /// exactly where the rows' folder icons start.
    static func leadingFrames(left: CGFloat, height: CGFloat, gap: CGFloat, buttons: [Slot]) -> [CGRect] {
        guard left.isFinite, height.isFinite, height >= 0, gap.isFinite, gap >= 0,
              buttons.allSatisfy({ $0.width.isFinite && $0.width >= 0 && $0.ink.isFinite && $0.ink >= 0 }) else { return [] }
        var frames: [CGRect] = []
        frames.reserveCapacity(buttons.count)
        var x = left
        for b in buttons {
            let maxX = x + b.width
            let nextX = x + (b.ink + gap)
            guard x.isFinite, maxX.isFinite, nextX.isFinite else { return [] }
            frames.append(CGRect(x: x, y: 0, width: b.width, height: height))
            x = nextX
        }
        return frames
    }

    /// Frame growth for the typewriter hover title. Leading buttons
    /// keep minX pinned (the title expands left to right and the glyph
    /// never shifts); trailing buttons keep maxX pinned. The width
    /// floor is minWidth and textPad is the breathing room around the
    /// measured ink. Pass ink 0 with textPad 0 for the resting reset.
    static func hoverFrame(current: CGRect, ink: CGFloat, minWidth: CGFloat, textPad: CGFloat, expandsLeftToRight: Bool) -> CGRect {
        let w = max(minWidth, ink + textPad)
        if expandsLeftToRight {
            return CGRect(x: current.minX, y: current.minY, width: w, height: current.height)
        }
        return CGRect(x: current.maxX - w, y: current.minY, width: w, height: current.height)
    }
}
