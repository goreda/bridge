// AVKit: AVPlayerView, the AppKit playback surface, plus the AVPlayer/AVPlayerLayer names this module
// re-exports on macOS.
//
// SOURCE OF EVERY SIGNATURE: AVKit's and AVFoundation's documented API. No file in the gor app target
// imports AVKit today (gor drives mpv); the module exists so an import resolves. Bodies are empty.
@_exported import Foundation
@_exported import AppKit
@_exported import AVFoundation

open class AVPlayerView: NSView {
    public override init(frame frameRect: CGRect) { super.init(frame: frameRect) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open var player: AVPlayer?
    open var controlsStyle: ControlsStyle = .default
    open var videoGravity: AVLayerVideoGravity = .resizeAspect
    public enum ControlsStyle: Int {
        case `default` = 0
        case inline = 1
        case floating = 2
        case none = 3
    }
}

open class AVPlayer: NSObject {
    public init(playerItem: AVPlayerItem?) { super.init() }
    public override init() { super.init() }
    open var currentItem: AVPlayerItem?
    open var rate: Float = 0
    open func play() {}
    open func pause() {}
    open func seek(to time: CMTime) {}
}
open class AVPlayerItem: NSObject {
    public init(asset: AVAsset) { super.init() }
    public init(url: URL) { super.init() }
    open var duration: CMTime { .zero }
    open var status: AVPlayerItem.Status { .unknown }
    public enum Status: Int { case unknown = 0, readyToPlay = 1, failed = 2 }
}
public struct AVLayerVideoGravity: Hashable, RawRepresentable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let resizeAspect = AVLayerVideoGravity(rawValue: "AVLayerVideoGravityResizeAspect")
    public static let resizeAspectFill = AVLayerVideoGravity(rawValue: "AVLayerVideoGravityResizeAspectFill")
    public static let resize = AVLayerVideoGravity(rawValue: "AVLayerVideoGravityResize")
}
open class AVPlayerLayer: CALayer {
    open var player: AVPlayer?
    open var videoGravity: AVLayerVideoGravity = .resizeAspect
}
