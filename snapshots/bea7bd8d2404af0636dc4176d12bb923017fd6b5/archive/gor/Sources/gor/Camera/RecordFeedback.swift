// Camera/RecordFeedback.swift
// Visible feedback for the camera: a live recording indicator (red dot and clock) and a black flash when a photo is taken.
// Uses: AppKit, Foundation, QuartzCore, Camera, Player
// Engine: none
import AppKit
import Foundation
import QuartzCore

// Set camera-feedback (owner 2026-12-06 11:02: "pressing record gives no visible sign that the recording started, only a
// check mark, too weak: add a clear live indicator while recording, in the menu item and in the player, for example a red dot
// and the time, gone when it stops"; "when a photo is taken the player must react: a reverse flash, black not white, a smooth
// fade"). Two small views' worth of work in one layer-backed view that sits above the chrome and never takes a click.
// The indicator is a pill at the top left of the player (red dot that pulses, "rec" and the running time); the menu item
// reads "recording 00:12" with a red dot while a recording runs and goes back to "record" when it stops. The flash is a black
// layer over the whole player whose opacity rises to a peak in 50 ms and falls to zero in 550 ms along an eased curve; it is
// a Core Animation keyframe animation, so it runs on the render server and costs no main-thread work after it starts.
// Cost: while recording one 0.5 s timer on the main thread that sets one string; the dot's pulse is one Core Animation
// animation. Measurement lines: "[camera] feedback:" in gor_direct.log.

/// The running time shown in the indicator and the menu, pure.
enum RecordClock {
    /// "00:07", "12:34", "1:02:03".
    static func label(seconds: TimeInterval) -> String {
        let total: Int = max(0, Int(seconds.rounded(.down)))
        let hours: Int = total / 3600
        let minutes: Int = (total % 3600) / 60
        let secs: Int = total % 60
        if hours > 0 { return String(format: "%d:%02d:%02d", hours, minutes, secs) }
        return String(format: "%02d:%02d", minutes, secs)
    }

    /// The pill's text: "rec 00:07".
    static func pillText(seconds: TimeInterval) -> String { "rec " + label(seconds: seconds) }

    /// The menu item's text while recording, without the red dot (the dot is drawn in the attributed title).
    static func menuText(seconds: TimeInterval) -> String { "recording " + label(seconds: seconds) }
}

/// The black photo flash over time, pure so a test pins it: zero at the start, linear to the peak at `rise`, then an eased
/// (smoothstep) fall to zero at `rise + fall`, zero after.
enum PhotoFlashShape {
    static let peak: Double = 0.6
    static let rise: Double = 0.05
    static let fall: Double = 0.55
    static var total: Double { rise + fall }

    static func opacity(at t: Double) -> Double {
        if t <= 0 || t >= total { return 0 }
        if t <= rise { return peak * (t / rise) }
        let u: Double = (t - rise) / fall
        let eased: Double = u * u * (3 - 2 * u)
        return peak * (1 - eased)
    }

    /// The keyframes of the animation: `samples` equal steps over the whole flash. With 12 steps the peak lands on a key.
    static func keyframes(samples: Int = 12) -> (times: [Double], values: [Double]) {
        let count: Int = max(2, samples)
        var times: [Double] = []
        var values: [Double] = []
        for index in 0...count {
            let fraction: Double = Double(index) / Double(count)
            times.append(fraction)
            values.append(opacity(at: fraction * total))
        }
        return (times, values)
    }
}

/// The pill's width for its text, in points (a monospaced-digit font, so the width only changes when the text gains hours).
func recordPillWidth(forText text: String) -> CGFloat {
    CGFloat(44 + text.count * 8)
}

final class CameraFeedbackView: NSView {
    private let flashLayer = CALayer()
    private let pillLayer = CALayer()
    private let dotLayer = CALayer()
    private let textLayer = CATextLayer()
    private var text: String = ""

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        guard let root = layer else { return }
        flashLayer.backgroundColor = NSColor.black.cgColor
        flashLayer.opacity = 0
        root.addSublayer(flashLayer)
        pillLayer.backgroundColor = NSColor.black.withAlphaComponent(0.6).cgColor
        pillLayer.cornerRadius = 13
        pillLayer.isHidden = true
        dotLayer.backgroundColor = NSColor.systemRed.cgColor
        dotLayer.cornerRadius = 5
        textLayer.font = NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .medium)
        textLayer.fontSize = 13
        textLayer.foregroundColor = NSColor.white.cgColor
        textLayer.alignmentMode = .left
        textLayer.contentsScale = NSScreen.main?.backingScaleFactor ?? 2
        pillLayer.addSublayer(dotLayer)
        pillLayer.addSublayer(textLayer)
        root.addSublayer(pillLayer)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    /// The view is a picture on top of the player: a click goes to what lies under it.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        flashLayer.frame = bounds
        placePill()
        CATransaction.commit()
    }

    private func placePill() {
        let width: CGFloat = recordPillWidth(forText: text)
        let height: CGFloat = 26
        pillLayer.frame = CGRect(x: 16, y: bounds.height - 16 - height, width: width, height: height)
        dotLayer.frame = CGRect(x: 10, y: (height - 10) / 2, width: 10, height: 10)
        textLayer.frame = CGRect(x: 26, y: (height - 17) / 2, width: width - 30, height: 17)
    }

    /// A recording runs (the pill shows and the dot pulses) or it does not (the pill is hidden).
    func setRecording(_ on: Bool, text newText: String) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        text = newText
        textLayer.string = newText
        pillLayer.isHidden = !on
        placePill()
        CATransaction.commit()
        if on {
            if dotLayer.animation(forKey: "pulse") == nil {
                let pulse = CABasicAnimation(keyPath: "opacity")
                pulse.fromValue = 1.0
                pulse.toValue = 0.25
                pulse.duration = 0.8
                pulse.autoreverses = true
                pulse.repeatCount = .infinity
                pulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                dotLayer.add(pulse, forKey: "pulse")
            }
        } else {
            dotLayer.removeAnimation(forKey: "pulse")
        }
    }

    /// The running time changed.
    func setText(_ newText: String) {
        guard newText != text else { return }
        setRecording(!pillLayer.isHidden, text: newText)
    }

    /// A photo was taken: black over the whole player, rising fast and fading smoothly. The model value stays 0, so the
    /// layer is clear again when the animation ends.
    func flash() {
        flashLayer.removeAnimation(forKey: "flash")
        let steps = PhotoFlashShape.keyframes()
        let animation = CAKeyframeAnimation(keyPath: "opacity")
        animation.values = steps.values.map { NSNumber(value: $0) }
        animation.keyTimes = steps.times.map { NSNumber(value: $0) }
        animation.duration = PhotoFlashShape.total
        animation.calculationMode = .linear
        animation.isRemovedOnCompletion = true
        flashLayer.add(animation, forKey: "flash")
    }
}

/// The one holder of the recording clock and the menu item; the camera (Camera/CameraLive.swift) calls it.
final class CameraFeedback {
    static let shared = CameraFeedback()
    private weak var view: CameraFeedbackView?
    /// The camera menu's record item (set when the menu is built), whose title shows the running time.
    weak var recordItem: NSMenuItem?
    private var since: Date?
    private var timer: Timer?

    func attach(_ newView: CameraFeedbackView) { view = newView }

    func recordingStarted(at start: Date = Date()) {
        dispatchPrecondition(condition: .onQueue(.main))
        since = start
        view?.setRecording(true, text: RecordClock.pillText(seconds: 0))
        refresh()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in self?.refresh() }
        print("[camera] feedback: record indicator on")
    }

    func recordingStopped() {
        dispatchPrecondition(condition: .onQueue(.main))
        guard let start = since else { return }
        let seconds: TimeInterval = Date().timeIntervalSince(start)
        since = nil
        timer?.invalidate()
        timer = nil
        view?.setRecording(false, text: "")
        recordItem?.attributedTitle = nil
        recordItem?.title = "record"
        print("[camera] feedback: record indicator off after \(RecordClock.label(seconds: seconds))")
    }

    func photoTaken() {
        dispatchPrecondition(condition: .onQueue(.main))
        view?.flash()
        print("[camera] feedback: photo flash")
    }

    private func refresh() {
        guard let start = since else { return }
        let seconds: TimeInterval = Date().timeIntervalSince(start)
        view?.setText(RecordClock.pillText(seconds: seconds))
        let title = NSMutableAttributedString(string: "\u{25CF} ", attributes: [.foregroundColor: NSColor.systemRed])
        title.append(NSAttributedString(string: RecordClock.menuText(seconds: seconds)))
        recordItem?.attributedTitle = title
    }
}
