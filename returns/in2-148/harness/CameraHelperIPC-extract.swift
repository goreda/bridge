import Foundation
enum CameraHelperIPC {
    /// Bumped when the wire schema changes; a version mismatch refuses
    /// the child rather than decoding against the wrong shape.
    static let protocolVersion = 1

    /// Set camera-effects (owner 2026-12-06 11:44 queue): the reactions the camera menu can trigger into the stream, as
    /// (wire name, menu title). The names are AVCaptureReactionType's case names (verified against Apple's AVCaptureReactionType
    /// page, 2026-12-06); the helper maps them. Menu titles stay lowercase like every gor menu title.
    static let reactions: [(name: String, title: String)] = [
        ("thumbsUp", "thumbs up"), ("thumbsDown", "thumbs down"), ("heart", "heart"), ("balloons", "balloons"),
        ("rain", "rain"), ("confetti", "confetti"), ("fireworks", "fireworks"), ("lasers", "lasers"),
    ]

    /// VNDetectFaceRectanglesRequest result, Vision normalized
    /// bottom-left-origin box. yaw/pitch/roll nil when Vision did not
    /// estimate a pose for this face.
    struct FaceRect: Codable, Equatable {
        var box: [Double]            // [minX, minY, width, height]
        var yaw: Double? = nil
        var pitch: Double? = nil
        var roll: Double? = nil
        var confidence: Double
        var faceCount: Int
    }

    /// VNDetectFaceLandmarksRequest result: same identity fields plus
    /// the four landmark point lists the parent's blink/distance/gaze
    /// math consumes. Points are Vision normalized coordinates relative
    /// to `box`, exactly VNFaceLandmarkRegion2D.normalizedPoints.
    struct FaceLandmarks: Codable, Equatable {
        var box: [Double]
        var yaw: Double? = nil
        var pitch: Double? = nil
        var roll: Double? = nil
        var confidence: Double
        var landmarksConfidence: Double
        var faceCount: Int
        var leftEye: [[Double]]? = nil
        var rightEye: [[Double]]? = nil
        var leftPupil: [[Double]]? = nil
        var rightPupil: [[Double]]? = nil
        // Set camera-face (owner 2026-12-06 11:12): the other Vision face regions, exactly VNFaceLandmarkRegion2D.normalizedPoints in
        // the region's own point count and order; additive and optional, nil where Vision returned no points.
        var faceContour: [[Double]]? = nil
        var leftEyebrow: [[Double]]? = nil
        var rightEyebrow: [[Double]]? = nil
        var nose: [[Double]]? = nil
        var noseCrest: [[Double]]? = nil
        var medianLine: [[Double]]? = nil
        var outerLips: [[Double]]? = nil
        var innerLips: [[Double]]? = nil
    }

    /// Two-region luma (face box vs everything else), 0...255 encoded
    /// units; mirrors TwoRegionLuma in ScreenCaptureEngine.swift.
    struct Luma2: Codable, Equatable { var face: Double; var room: Double; var combined: Double }

    /// PoseFrameQuality.measure result (bounded face/eye luma samples).
    struct Quality: Codable, Equatable { var mean: Double; var contrast: Double; var clipped: Double }

    /// VNDetectHumanHandPoseRequest result (set hand-gestures): the first hand's 21 joints in HandJoint order, each
    /// [x, y, confidence] in Vision normalized bottom-left coordinates of the unmirrored picture; a joint Vision did
    /// not return is [0, 0, 0].
    struct HandPose: Codable, Equatable {
        var joints: [[Double]]
        var confidence: Double
        var handCount: Int
    }

    /// One camera frame's typed readings. `processed == false` is a
    /// minimal tick: the single Vision slot was busy, so only the
    /// scalar and settle fields are meaningful. Ticks keep the 0.25 s
    /// ambient scalar fallback and the settle gate advancing while a
    /// Vision call is hung; they carry no face data (a stuck request
    /// must never be represented by a cached box).
    struct Frame: Codable, Equatable {
        var generation: UInt64       // consumer lifecycle generation
        var window: UInt64           // ambient settle window id
        var now: Double              // CACurrentMediaTime in the helper (same mach clock base)
        var pts: Double              // frame presentation time in seconds, -1 when unknown
        var age: Double              // host - pts at capture, -1 when unknown
        var pixelWidth: Int
        var pixelHeight: Int
        var ambientOnly: Bool
        var settled: Bool            // this frame's AE/AWB converged
        var consecutiveSettled: Int
        var seenFirstSettled: Bool
        var ambientSettled: Bool     // consecutiveSettled >= required streak
        var processed: Bool          // Vision ran on this frame
        var visionFailed: Bool       // perform() threw
        var visionMS: Double         // perform() wall time, 0 when not run
        /// Bounded-watchdog token (arch-196b C2): the helper's Vision
        /// epoch at admission. A frame whose token the helper later
        /// reports via "vision-cancelled" must be dropped by the
        /// parent, exactly the in-process visionEpochIsCurrent gate.
        var visionToken: UInt64 = 0
        /// Empty = legacy/ambient frame; head = independent rectangles; blink = landmark worker; hand = hand-pose worker.
        var delivery: String? = nil
        var rect: FaceRect? = nil
        var landmarks: FaceLandmarks? = nil
        var lumaFull: Double? = nil
        var lumaRectFace: Luma2? = nil      // two-region around the rect face box
        var lumaLandmarkFace: Luma2? = nil  // two-region around the landmark face box
        var quality: Quality? = nil
        var exposureChanging: Double // 1/0, -1 when the device is unknown
        /// Hand-pose worker reading (delivery "hand", set hand-gestures). Additive and optional (decodeIfPresent),
        /// like delivery: an older parent ignores it, a frame without it decodes as no hand.
        var hand: HandPose? = nil
        /// Set camera-wire-multi (owner 2026-12-06 11:49): the other people Vision saw on this frame, additive and
        /// optional like hand. The primary person keeps the single fields above: gestures, blink, gaze and luma keep
        /// reading them. At most WireMulti.maxFaces/maxHands - 1 entries.
        var extraRects: [FaceRect]? = nil
        var extraLandmarks: [FaceLandmarks]? = nil
        var extraHands: [HandPose]? = nil
    }

    /// Parent -> helper. Only cmd is required; the remaining fields are
    /// read for cmd == "configure" and window for "reset-settling".
    struct Command: Codable, Equatable {
        var cmd: String              // configure | reset-settling | stop | shutdown | blink-boost
        var generation: UInt64 = 0
        var window: UInt64 = 0
        var headPose: Bool = false
        var blink: Bool = false
        var ambientOnly: Bool = false
        // 197i: additive and optional (decodeIfPresent), so an old helper
        // ignores the field and a new helper tolerates its absence; the
        // unknown cmd string is a no-op on an old helper (default: break).
        var blinkBoostUntil: Double? = nil
        // Set hand-gestures: run the hand-pose worker. Additive and optional like blinkBoostUntil; nil = off.
        var hand: Bool? = nil
        // Set camera-wire-multi: the workers collect every person they see (up to WireMulti.maxFaces/maxHands), not only
        // the primary one. Additive and optional like hand; nil = the primary person only.
        var multi: Bool? = nil
        // Set camera-live: the camera view's stream endpoint ("127.0.0.1:<port>", mpv listens there). Additive and optional
        // like hand; nil = no camera view.
        var video: String? = nil
        // Set camera-record: the capture choices and the recording (all optional and additive, like video).
        var device: String? = nil        // AVCaptureDevice.uniqueID; nil = the default front camera
        var quality: String? = nil       // "auto" | "<w>x<h>" (a real size of the device); nil = auto
        var record: String? = nil        // movie path while the camera records; nil = not recording
        var recordAudio: Bool? = nil     // the microphone goes into the movie
        var recordMirror: Bool? = nil    // the movie is marked mirrored (track transform, no pixel work)
        // Set camera-pip: the pip window's stream endpoint ("127.0.0.1:<port>", the app listens there); additive and optional.
        var pip: String? = nil
        // Set camera-effects: Center Stage from the camera menu (the helper owns the session, so the choice rides every
        // configure; the app is the control-mode owner). Additive and optional; nil = off (the H2 probe's default).
        var centerStage: Bool? = nil
        // Set camera-effects: for cmd "perform-reaction", the reaction's name (CameraHelperIPC.reactions). Additive and
        // optional; an old helper ignores the unknown cmd.
        var reaction: String? = nil
        // gor's own effects (Camera/GorEffects.swift, owner 2026-12-06 15:17): levels 1 low, 2 medium, 3 high; nil = off.
        // Additive and optional like reaction.
        var gorBlur: Int? = nil
        var gorLight: Int? = nil
    }

    /// Set camera-record: what the parent's camera menu chose, carried by every configure (Camera/CameraLive.swift CameraCapture).
    struct Capture: Equatable {
        var device: String? = nil
        var quality: String? = nil
        var record: String? = nil
        var recordAudio: Bool = false
        var recordMirror: Bool = false
        var pip: String? = nil // set camera-pip
        var gorBlur: Int = 0 // gor effects, 0 = off
        var gorLight: Int = 0
        func apply(to command: inout Command) {
            command.pip = pip
            command.gorBlur = gorBlur > 0 ? gorBlur : nil
            command.gorLight = gorLight > 0 ? gorLight : nil
            command.device = device
            command.quality = quality
            command.record = record
            command.recordAudio = record != nil ? recordAudio : nil
            command.recordMirror = record != nil ? recordMirror : nil
        }
    }

    /// Helper -> parent. Only ev is always meaningful; the rest apply
    /// per kind: hello (version, pid), state (state, generation,
    /// running, reason), log (channel, message), frame (frame),
    /// vision-cancelled (token: the expired watchdog token, C2).
    struct Event: Codable, Equatable {
        var ev: String               // hello | state | frame | log | vision-cancelled
        var version: Int = 0
        var pid: Int32 = 0
        var state: String = ""       // running | stopped | failed
        var generation: UInt64 = 0
        var running: Bool = false    // for stopped: hardware still running (stop failed)
        var reason: String = ""
        var channel: String = ""     // media -> Diag.mediaRecord, diag -> Diag.log
        var message: String = ""
        var frame: Frame? = nil
        var token: UInt64 = 0        // for vision-cancelled
        // Set camera-live, ev "video": the camera view's picture size for the endpoint in message (optional, additive).
        var width: Int? = nil
        var height: Int? = nil
        // Set camera-effects-state, ev "effects": the user-only video effects as the helper's device reports them
        // (nil = not readable on this macOS). Optional and additive like width/height: only the system panel changes them.
        var portrait: Bool? = nil
        var studioLight: Bool? = nil
        // ev "video": the sizes this camera really delivers at 30 fps, "<w>x<h>", largest first (optional, additive; owner 17:06).
        var sizes: [String]? = nil
    }

    static func encode<T: Encodable>(_ value: T) -> Data {
        var data = (try? JSONEncoder().encode(value)) ?? Data()
        data.append(0x0A)
        return data
    }
    static func decodeCommand(_ line: Data) -> Command? {
        guard !line.isEmpty, line.count <= maxLineBytes else { return nil }
        return try? JSONDecoder().decode(Command.self, from: line)
    }
    static func decodeEvent(_ line: Data) -> Event? {
        guard !line.isEmpty, line.count <= maxLineBytes else { return nil }
        return try? JSONDecoder().decode(Event.self, from: line)
    }

    /// A single frame line is a few KB; 1 MB rejects garbage without
    /// bounding a legitimate reading.
    static let maxLineBytes = 1_000_000

    /// Incremental NDJSON splitter for pipe reads: partial lines wait
    /// for their newline; an over-long line without a newline is
    /// dropped rather than accumulated without bound.
    struct LineSplitter {
        private var buffer = Data()
        mutating func push(_ chunk: Data) -> [Data] {
            buffer.append(chunk)
            var lines: [Data] = []
            while let nl = buffer.firstIndex(of: 0x0A) {
                lines.append(Data(buffer[buffer.startIndex..<nl]))
                buffer.removeSubrange(buffer.startIndex...nl)
            }
            if buffer.count > CameraHelperIPC.maxLineBytes { buffer.removeAll(keepingCapacity: false) }
            return lines
        }
    }
}
