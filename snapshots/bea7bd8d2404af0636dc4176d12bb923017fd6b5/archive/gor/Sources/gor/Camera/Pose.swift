// Camera/Pose.swift
// Head pose: measured head pose, pupil-distance zoom scale, frame quality and measurement validity.
// Uses: Foundation, CoreVideo
// Engine: both
import Foundation
import CoreVideo

// MARK: - HeadPose.swift

// MARK: - PoseContinuity
/// Six channels, independent velocity histories. A one-frame impulse is dropped before filtering.
struct PoseContinuity {
    private var previous:[Double]?, previousT:Double?
    private var velocities=[[Double]](repeating:[],count:6)
    private var held=[Double](repeating:0,count:6)
    private var pendingOutliers=[Bool](repeating:false,count:6)
    private var lost=false, reacquireAt:Double?, reacquireFrom=[Double](repeating:0,count:6)
    mutating func faceLost() { lost=true }
    mutating func accept(_ raw:[Double],t:Double,heldChannels:Set<Int>=[]) -> (values:[Double],outlier:Bool,reacquire:Bool) {
        guard raw.count==6,raw.allSatisfy({$0.isFinite}),t.isFinite else { return (held,true,false) }
        var values=raw; var dropped=false
        if let prev=previous, let pt=previousT, t>pt, t-pt<0.25, !lost {
            let dt=t-pt
            for i in 0..<6 {
                if heldChannels.contains(i) {values[i]=prev[i];continue}
                let v=(raw[i]-prev[i])/dt, h=velocities[i]
                if h.count>=12 {
                    let mean=h.reduce(0,+)/Double(h.count)
                    let variance=h.reduce(0) {$0+($1-mean)*($1-mean)}/Double(h.count)
                    let sigma=sqrt(variance)
                    if abs(v-mean)>4*max(sigma,1e-6), !pendingOutliers[i] {
                        pendingOutliers[i]=true;values[i]=prev[i];dropped=true;continue
                    }
                    pendingOutliers[i]=false
                }
                velocities[i].append(v)
                if velocities[i].count>60 { velocities[i].removeFirst() }
            }
        }
        if lost { reacquireAt=t;reacquireFrom=held;velocities=[[Double]](repeating:[],count:6);lost=false }
        previous=values;previousT=t
        if let start=reacquireAt {
            let a=max(0,min(1,(t-start)/0.150)), ease=a*a*(3-2*a)
            for i in 0..<6 { values[i]=reacquireFrom[i]+(values[i]-reacquireFrom[i])*ease }
            if a>=1 { reacquireAt=nil }
        }
        for i in heldChannels where values.indices.contains(i) {values[i]=held[i]}
        held=values
        return (values,dropped,reacquireAt != nil)
    }
}

/// Owner-authorized pose-only diagnostics: no images, audio, file names, or media content.
final class PoseTraceRing {
    static let shared=PoseTraceRing()
    /// Set camera-wire-tune (owner 2026-12-17 13:43 item 3): the newest measured face box in PICTURE units (0...1, x left to right,
    /// y BOTTOM up, Vision's own origin). The "[wire] rects" line prints it next to the fitted rectangle the wire is drawn into, so
    /// "the wire is smaller than the face" reads on one line instead of two. Written on the camera queue, read on main; the ring's
    /// own lock guards it. Empty when no face has been measured or the face was lost.
    private var latestFaceBox: [Double] = []
    func noteFaceBox(_ box: [Double], pictureW: Double, pictureH: Double) {
        // A zero-size box is not a measurement: writing it would print face=0.0,0.0,0.0x0.0, which reads as a real box to anyone
        // scanning the log. Too small to be a face is the same answer as no face: the ring keeps what it had, and the faceLost
        // path clears it when the tracker says the face is gone.
        guard box.count == 4, box[2] > 0, box[3] > 0, pictureW > 0, pictureH > 0 else { return }
        let units: [Double] = [box[0] / pictureW, box[1] / pictureH, box[2] / pictureW, box[3] / pictureH]
        guard units.allSatisfy({ $0.isFinite }) else { return }
        lock.lock(); latestFaceBox = units; lock.unlock()
    }
    func currentFaceBox() -> [Double] { lock.lock(); defer { lock.unlock() }; return latestFaceBox }
    private let lock=NSLock()
    private var rows:[(Double,String)]=[]
    private let traceSession=UUID().uuidString
    private let traceBuild=BuildID.value()
    private var resetSequence=0
    private var lastLiveWrite=0.0
    private let liveQueue=DispatchQueue(label:"gor.pose.live",qos:.utility)
    func append(t:Double,raw:[Double],filtered:[Double],confidence:Double,faceLost:Bool,outlier:Bool,reacquire:Bool,euro:[Double]=[],bands:[Double]=[],pupils:[Double]=[],distanceMode:Int=0,eyeHold:Bool=false,eyeApertures:[Double]=[],frameQuality:[Double]=[],structureReason:Int=0,pairedPupils:[Double]=[],eyeGeometry:[Double]=[],eyeWidths:[Double]=[],faceBox:[Double]=[],landmarkBox:[Double]=[],poseAngles:[Double]=[],framePTS:Double = -1,action:String="sample") {
        lock.lock()
        // Set camera-wire-tune: a lost face has no box to compare with, so the "[wire] rects" line reads face=none again.
        if faceLost { latestFaceBox = [] }
        if action != "sample" {resetSequence += 1}
        let sequence=resetSequence;lock.unlock()
        func finite(_ values:[Double])->[Double] {values.allSatisfy{$0.isFinite} ? values:[]}
        let obj:[String:Any] = ["traceSession":traceSession,"traceBuild":traceBuild,"resetSequence":sequence,"action":action,"pairedPupils":finite(pairedPupils),"eyeGeometry":finite(eyeGeometry),"eyeWidths":finite(eyeWidths),"faceBox":finite(faceBox),"landmarkBox":finite(landmarkBox),"poseAngles":finite(poseAngles),"framePTS":framePTS,"t":t,"raw":raw,"filtered":filtered,"confidence":confidence,
                              "faceLost":faceLost,"outlier":outlier,"reacquire":reacquire,"euro":euro,"bands":bands,"pupils":pupils,"distanceMode":distanceMode,"eyeHold":eyeHold,"eyeApertures":eyeApertures,"frameQuality":frameQuality,"structureReason":structureReason]
        guard let data=try? JSONSerialization.data(withJSONObject:obj,options:.sortedKeys),let row=String(data:data,encoding:.utf8) else { return }
        lock.lock();rows.append((t,row))
        // 5min at <=120fps; also bound memory if a source reports unreasonable timestamps.
        if let cut=rows.firstIndex(where: {$0.0>=t-300}),cut>0 { rows.removeFirst(cut) }
        if rows.count>36000 { rows.removeFirst(rows.count-36000) }
        let live=t-lastLiveWrite>=5;if live {lastLiveWrite=t};lock.unlock()
        if live {writeLive()}
    }
    private func writeLive() {
        lock.lock();let text=rows.map{$0.1}.joined(separator:"\n");lock.unlock()
        guard let dir=FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask).first?.appendingPathComponent("gor/pose-traces") else{return}
        // Existing pose-only consent, now also carrying numeric pupil geometry192d.
        liveQueue.async {
            do {
                try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
                let url=dir.appendingPathComponent("current.jsonl")
                try Data((text+"\n").utf8).write(to:url,options:.atomic)
                try FileManager.default.setAttributes([.posixPermissions:0o600],ofItemAtPath:url.path)
            } catch { }
        }
    }
    @discardableResult func writeOnQuit() -> URL? {
        lock.lock();let text=rows.map {$0.1}.joined(separator:"\n");lock.unlock()
        guard !text.isEmpty,let dir=FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask).first?.appendingPathComponent("gor/pose-traces") else { return nil }
        do {
            try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
            let url=dir.appendingPathComponent("pose-\(UUID().uuidString).jsonl")
            guard FileManager.default.createFile(atPath:url.path,contents:Data((text+"\n").utf8),attributes:[.posixPermissions:0o600]) else { return nil }
            return url
        } catch { return nil }
    }
}

// MARK: - LatestPoseSlot
/// At most one pending continuous-control payload. Discrete commands are never coalesced.
final class LatestPoseSlot {
    struct Value { let payload:String;let at:Double;let epoch:UInt64 }
    private let lock=NSLock()
    private var pending:Value?, draining=false, epoch:UInt64=0
    private var closed=false
    private(set) var replaced=0
    /// true means caller must schedule the one drain. Subsequent offers only replace the pending value.
    func offer(_ payload:String,at:Double)->Bool {
        lock.lock();defer{lock.unlock()}
        if closed{return false}
        if pending != nil {replaced+=1}
        pending=Value(payload:payload,at:at,epoch:epoch)
        if draining{return false};draining=true;return true
    }
    func take()->Value? {lock.lock();defer{lock.unlock()};let v=pending;pending=nil;return v}
    func current(_ e:UInt64)->Bool {lock.lock();defer{lock.unlock()};return !closed && e==epoch}
    /// Called after one send. true schedules another drain at the BACK of the shared command queue,
    /// so a flood of camera updates cannot monopolize keyboard/seek/pause commands.
    func finish()->Bool {lock.lock();defer{lock.unlock()};if pending != nil{return true};draining=false;return false}
    func clear() {lock.lock();epoch &+= 1;pending=nil;lock.unlock()}
    func close() {lock.lock();closed=true;epoch &+= 1;pending=nil;lock.unlock()}
}

/// Continuous camera/UI state has one pending main-queue callback, never a FIFO of old frames.
final class LatestMainFrame {
    private let lock=NSLock()
    private var pending:(()->Void)?,scheduled=false
    func submit(_ work:@escaping ()->Void) {
        lock.lock();pending=work
        if scheduled {lock.unlock();return}
        scheduled=true;lock.unlock()
        DispatchQueue.main.async { [weak self] in self?.drain() }
    }
    private func drain() {
        lock.lock();let work=pending;pending=nil;lock.unlock()
        work?()
        lock.lock()
        if pending != nil {lock.unlock();DispatchQueue.main.async { [weak self] in self?.drain() }}
        else {scheduled=false;lock.unlock()}
    }
}

/// A found frame must not erase an unconsumed loss when continuous frames are coalesced.
final class FrameLossLatch {
    private let lock=NSLock()
    private var lost=false
    func mark() {lock.lock();lost=true;lock.unlock()}
    func consume()->Bool {lock.lock();defer{lock.unlock()};let v=lost;lost=false;return v}
}

// MARK: - BlinkControl
/// Index-free PCA eye aperture and the per-session temporal detector.
enum EyeAperture {
    static func ear(_ pts: [(Double,Double)]) -> Double? {
        guard pts.count >= 6 else { return nil }
        let n = Double(pts.count), cx = pts.reduce(0) {$0+$1.0}/n, cy = pts.reduce(0) {$0+$1.1}/n
        var xx=0.0, yy=0.0, xy=0.0
        for (x,y) in pts { let dx=x-cx,dy=y-cy; xx+=dx*dx; yy+=dy*dy; xy+=dx*dy }
        let a = 0.5 * atan2(2*xy,xx-yy), c=cos(a), s=sin(a)
        let along = pts.map { ($0.0-cx)*c+($0.1-cy)*s }
        let across = pts.map { -($0.0-cx)*s+($0.1-cy)*c }
        let w = (along.max() ?? 0)-(along.min() ?? 0)
        guard w > 1e-9 else { return nil }
        return ((across.max() ?? 0)-(across.min() ?? 0))/w
    }
}
struct BlinkControlDetector {
    enum Event: String { case blink, deliberate, doubleBlink }
    private var openL:[Double]=[], openR:[Double]=[]
    private var closedAt:Double?, lastBlink:Double?, lastT:Double?
    private var armedOpenSince:Double?
    mutating func reset() { self = BlinkControlDetector() }
    private func median(_ a:[Double]) -> Double { let s=a.sorted(); return s[s.count/2] }
    mutating func feed(t:Double,left:Double?,right:Double?) -> Event? {
        defer { lastT=t }
        guard let l=left,let r=right,l.isFinite,r.isFinite,l>=0,r>=0 else { closedAt=nil;lastBlink=nil;armedOpenSince=nil;return nil }
        // A missing interval cannot establish a physical closure duration or a double blink.
        if let lastT, t-lastT > 0.1 {closedAt=nil;lastBlink=nil;armedOpenSince=nil}
        if openL.isEmpty { if l>0 && r>0 {openL=[l];openR=[r]};return nil }
        let bl=median(openL), br=median(openR)
        let closed=l<0.45*bl && r<0.45*br
        if l>=0.65*bl && r>=0.65*br {if armedOpenSince==nil{armedOpenSince=t}}
        if closed {
            guard let armedOpenSince,t-armedOpenSince>=0.35 else{return nil}
            if closedAt == nil {closedAt=t};return nil
        }
        if l>=0.65*bl && r>=0.65*br {
            openL.append(l);openR.append(r)
            if openL.count>121 { openL.removeFirst();openR.removeFirst() }
        }
        guard let start=closedAt else { return nil }; closedAt=nil
        let dur=t-start
        if dur>=0.450 { lastBlink=nil;return .deliberate }
        guard dur>=0.060 && dur<=0.400 else { return nil }
        if let prev=lastBlink,t-prev<=0.700 { lastBlink=nil;return .doubleBlink }
        lastBlink=t;return .blink
    }
}

/// Conservative measured-lid visual channel, separate from the double-blink event recognizer.
/// Timing/thresholds are engineering choices, not physiological measurements.
struct IntentionalEyeClosure {
    /// gor.vr.blinkAnalog (default ON). false = the previous binary 0/1 amount, byte-identical behaviour.
    static var analog = true
    private var open:[Double]=[]
    private var smoothed=1.0,candidateAt:Double?,lastT:Double?
    private var closed=false
    private(set) var amount=0.0
    mutating func reset(){self=IntentionalEyeClosure()}
    mutating func feed(t:Double,left:Double?,right:Double?,reliable:Bool)->Double {
        defer{lastT=t}
        guard reliable,let l=left,l.isFinite,l>=0 else {candidateAt=nil;closed=false;amount=0;return 0}
        if open.count<12 {if l>0{open.append(l)};return 0}
        let b=open.sorted()[open.count*3/4],ratio=max(0,min(1,l/max(b,1e-9)))
        smoothed=0.65*ratio+0.35*smoothed
        if ratio>0.85{open.append(l);if open.count>121{open.removeFirst()}}
        if smoothed<0.45 {if candidateAt==nil{candidateAt=t};if t-candidateAt!>=0.060 {closed=true}}
        else if smoothed>0.65 {candidateAt=nil;closed=false}
        // Analog: the lid follows the measured aperture (no 60 ms hold on the VISUAL amount, which the gesture detector keeps).
        amount=Self.analog ? max(0,min(1,(0.85-smoothed)/(0.85-0.35))) : (closed ? 1:0)
        return amount
    }
}

/// Clean bilateral double blink seeks; Control-held single blink toggles playback.
/// The caller selects seek direction from live Cmd. Reliable fresh frames only; no hold/wink action.
struct EyeGestureCommands {
    /// gor.vr.blinkRobust (default ON). false = the previous thresholds and cancel rules, byte-identical behaviour.
    static var robust = true
    static var seriesWindow: Double { robust ? 1.200 : 0.950 }   // end of blink 1 -> end of blink 2
    static var blinkMin: Double { robust ? 0.025 : 0.060 }       // about one 30 fps frame interval, a fast blink is ~1-2 closed frames
    static var blinkMax: Double { robust ? 0.600 : 0.500 }
    static let maxFrameGap = 0.300
    static var closeBelow: Double { robust ? 0.55 : 0.45 }       // 14:51 owner item 11: a weaker lid closure still counts as a blink
    static let openAbove = 0.65
    // 14:51 owner item 11: a blink completes at the reopen threshold, which sits lower than openAbove (hysteresis kept above closeBelow),
    // so the double-blink seek fires on an earlier frame; openAbove still gates the baseline samples and the open dwell.
    static var reopenAbove: Double { robust ? 0.62 : 0.65 }
    // 14:51 owner item 11: rapid blinks seek in series. After a seek the series stays armed from that reopening, so every further
    // blink inside seriesWindow seeks too (the old rule disarmed after each pair, so blinks 3, 5, ... only armed). robust OFF = old rule.
    static var serial: Bool { robust }
    // Owner 2026-12-08 03:25 tour item 4 (also pinned by Block185 19:20): a serial run seeks +120 s per completed link
    // (relative seeks accumulate); after the FIRST link fires the window narrows to seriesWindowAfter, so an uninterrupted
    // run chains fast and nothing waits. robust OFF = the shipped 60 s / disarm-after-pair rule, byte-identical.
    static var seekSeconds: Int { robust ? 120 : 60 }
    static var seriesWindowAfter: Double { robust ? 0.600 : 0.950 }   // end of the last link -> end of the next blink, once the run is firing
    static var openDwell: Double { robust ? 0.030 : 0.060 }      // open time needed before the next closure may start
    static var toleratedMisses: Int { robust ? 4 : 2 }           // robust: isolated unreliable/landmark-less frames hold state (item 11: lids shut lowers landmark confidence for ~4 frames)
    // 197i cadence layer (gor.vr.blinkCadence, default ON; OFF = byte-identical
    // shipped behaviour). The 196v thermal stride admits the blink pass every
    // 5th frame (~2 Hz at the 10 fps floor); the shipped gates encode a 30 fps
    // sampling assumption, so at 2 Hz the detector reset on every sample and a
    // double blink could NEVER fire (measured 0% at all speeds in
    // tools/head_pose/blink_cadence.py). Each constant below wraps a shipped
    // gate in max(shipped, k * measured sample interval), so 30/10 fps
    // behaviour is unchanged and only the throttled regime adapts.
    static var cadenceAdaptive = true
    static let cadenceGapK = 1.25      // one missing sample never cancels; a true stall still does
    static let cadenceFreshK = 0.75    // the freshest frame at 2 Hz is ~0.5 s old and still current
    static let cadenceEpisodeK = 1.25  // a one-sample closure's observed duration is the interval
    static let cadenceSeriesK = 1.0    // beyond the 10 fps floor cadence the window extends by the extra interval
    static let cadenceSeriesFloor = 0.1
    static let cadenceSoftBelow = 0.80 // weak closure edge: lid falling but above closeBelow
    /// While set, the helper should admit every blink frame (not 1-in-5) so
    /// the episode in progress resolves at full cadence. Read by Sensing
    /// after each feed; sent as the additive "blink-boost" helper command.
    private(set) var blinkBoostUntil: Double? = nil
    enum Command: Equatable {
        case seek(Int), playPause
        /// A seek is relative and safe to apply late, so it may arrive older than a play/pause toggle (item 11: a double blink
        /// whose command crossed the pipeline slowly was silently dropped). robust OFF = the old 0.3 s for both.
        var maxDeliveryAge: Double {
            switch self {
            case .seek: return EyeGestureCommands.robust ? 0.600 : EyeGestureCommands.maxFrameGap
            case .playPause: return EyeGestureCommands.maxFrameGap
            }
        }
        var diagnosticFields: String {
            switch self {
            case let .seek(seconds): return "\"seconds\":\(seconds)"
            case .playPause: return "\"action\":\"playPause\""
            }
        }
    }
    private var previousControlHeld = false
    /// True once the current series has fired its first seek: the window narrows (tour item 4).
    private var seriesFired = false
    private var baselineL:[Double]=[],baselineR:[Double]=[]
    private var start:Double?,lastT:Double?,openSince:Double?,lastAt:Double?,misses=0
    private var gaps:[Double]=[]
    private var softArmed = true
    mutating func reset(){self=EyeGestureCommands()}
    private mutating func cancel(){start=nil;lastAt=nil;openSince=nil;blinkBoostUntil=nil;seriesFired=false}
    /// Median of the last 7 usable sample intervals, nil until 3 are measured.
    private var cadence: Double? {
        let usable = gaps.suffix(7)
        guard usable.count >= 3 else { return nil }
        return usable.sorted()[usable.count / 2]
    }
    /// (gapCancel, freshness, blinkMax, seriesWindow) with the cadence layer
    /// applied. Without cadenceAdaptive, or at 30/10 fps, these are exactly
    /// the shipped constants.
    private func seriesLimit(afterFirst: Bool) -> Double {
        let base = afterFirst ? Self.seriesWindowAfter : Self.seriesWindow
        guard Self.cadenceAdaptive, let c = cadence else { return base }
        return base + Self.cadenceSeriesK * max(0.0, c - Self.cadenceSeriesFloor)
    }
    private var limits: (Double, Double, Double, Double) {
        guard Self.cadenceAdaptive, let c = cadence else {
            return (Self.maxFrameGap, Self.maxFrameGap, Self.blinkMax, seriesLimit(afterFirst: seriesFired))
        }
        return (max(Self.maxFrameGap, Self.cadenceGapK * c),
                max(Self.maxFrameGap, Self.cadenceFreshK * c),
                max(Self.blinkMax, Self.cadenceEpisodeK * c),
                seriesLimit(afterFirst: seriesFired))
    }
    private func median(_ v:[Double])->Double {let s=v.sorted();return s[s.count/2]}
    mutating func feed(t:Double,left:Double?,right:Double?,reliable:Bool,frameAge:Double=0)->Int? {
        if case let .seek(seconds)? = feedCommand(t:t,left:left,right:right,reliable:reliable,frameAge:frameAge) { return seconds }
        return nil
    }
    mutating func feedCommand(t:Double,left:Double?,right:Double?,reliable:Bool,frameAge:Double=0,controlHeld:Bool=false)->Command? {
        // A modifier change cannot convert half a gesture or join blink series.
        if controlHeld != previousControlHeld { cancel(); previousControlHeld = controlHeld }
        let (gapLimit, freshLimit, blinkMaxEff, seriesEff) = limits
        let prevT=lastT;lastT=t
        let fresh=frameAge.isFinite && frameAge>=0 && frameAge<=freshLimit
        let usable=reliable && fresh && (left.map{$0.isFinite && $0>=0} ?? false) && (right.map{$0.isFinite && $0>=0} ?? false)
        guard usable,let l=left,let r=right else {
            misses+=1
            // robust: a single dropped landmark frame between two blinks must not erase the series
            if !(Self.robust && fresh && misses<=Self.toleratedMisses) {cancel()}
            return nil
        }
        misses=0
        if let prevT {
            let gap = t - prevT
            // Bootstrap: with fewer than 3 measured intervals there is no
            // cadence estimate, so a slow stream must not cancel yet (the
            // shipped gate cancels every 2 Hz sample and the 12-sample
            // baseline never fills - measured in blink_cadence.py).
            let bootstrapped = !Self.cadenceAdaptive || gaps.count >= 3
            if bootstrapped && (gap > gapLimit || t <= prevT) {cancel();return nil}
            if !bootstrapped && t <= prevT {cancel();return nil}
            if Self.cadenceAdaptive {
                gaps.append(min(gap, 1.0))   // clamp: a stall must not inflate the estimate
                if gaps.count > 21 { gaps.removeFirst() }
            }
        }
        if baselineL.count<12 {
            if l>0,r>0 {baselineL.append(l);baselineR.append(r)}
            return nil
        }
        let lr=l/max(median(baselineL),1e-9),rr=r/max(median(baselineR),1e-9)
        let closed=lr<Self.closeBelow && rr<Self.closeBelow, opened=lr>Self.openAbove && rr>Self.openAbove,
            reopened=lr>Self.reopenAbove && rr>Self.reopenAbove
        if let lastAt,t-lastAt>seriesEff {self.lastAt=nil;seriesFired=false;if start==nil {blinkBoostUntil=nil}}
        if opened {
            if openSince==nil {openSince=t}
            if Self.cadenceAdaptive,t-(openSince ?? t)>=Self.openDwell {softArmed=true}
            baselineL.append(l);baselineR.append(r)
            if baselineL.count>121 {baselineL.removeFirst();baselineR.removeFirst()}
        }
        if reopened {
            if let start {
                self.start=nil
                guard t-start>=Self.blinkMin,t-start<=blinkMaxEff else {lastAt=nil;return nil}
                if controlHeld { lastAt=nil; blinkBoostUntil=nil; return .playPause }
                if lastAt != nil {
                    if Self.serial {
                        lastAt=t   // the series continues from this reopening: the next blink inside seriesWindowAfter seeks again
                        seriesFired=true
                        if Self.cadenceAdaptive {blinkBoostUntil=t+seriesLimit(afterFirst: true)}
                    } else {lastAt=nil;blinkBoostUntil=nil;seriesFired=false}
                    return .seek(Self.seekSeconds)
                }
                lastAt=t
                // A completed first blink: hold full cadence for the series window.
                if Self.cadenceAdaptive {blinkBoostUntil=t+seriesEff}
            } else if Self.cadenceAdaptive,lastAt==nil {
                blinkBoostUntil=nil   // episode resolved, eyes open
            }
            return nil
        }
        guard closed else {
            // robust: the half-open frames of a reopening lid belong to the same blink (the old code cancelled here,
            // so any blink that reopened over 2+ frames was dropped); only the blinkMax dwell ends it
            if Self.robust,let st=start,t-st<=blinkMaxEff {return nil}
            start=nil
            // Weak edge (197i): lid clearly falling but not yet below
            // closeBelow. At 2 Hz a 0.2 s closure is sampled only ~1/3 of
            // the time (measured), so boost on the falling edge too;
            // re-arms only after a clean open sample, so a held squint
            // boosts once.
            if Self.cadenceAdaptive,softArmed,openSince != nil,min(lr,rr)<Self.cadenceSoftBelow {
                softArmed=false
                blinkBoostUntil=t+max(0.4,2.0*(cadence ?? 0.0))
            }
            return nil
        }
        if start==nil {
            guard let openSince,t-openSince>=Self.openDwell else {return nil}
            start=t;self.openSince=nil
            // Closure edge: hold full cadence until the episode resolves.
            if Self.cadenceAdaptive {blinkBoostUntil=t+blinkMaxEff+2.0*(cadence ?? 0.0)}
        }
        return nil
    }
}

/// Both eyes closed for longer than `holdS` -> .closedLong once; first clean both-open sample afterwards -> .reopened.
/// Pure state machine. The caller owns "was playing" and "paused by this gesture": .closedLong must pause only
/// playing media, .reopened must resume only media this gesture paused. Unreliable/stale/missing samples never
/// count as closed or as reopened (a gap inside a closure restarts the timer, a gap after .closedLong holds state).
/// Single/double blinks (<= 0.6 s) never reach holdS, so the bilateral-double seek path is unaffected.
struct LongClosurePause {
    enum Action: Equatable { case closedLong, reopened }
    static let holdS = 2.0
    static let closeBelow = 0.50, openAbove = 0.65
    static let maxGapS = 0.300
    private var base:[Double]=[], baseR:[Double]=[]
    private var closedSince:Double?, lastT:Double?, fired=false
    mutating func reset(){self=LongClosurePause()}
    private func median(_ v:[Double])->Double{let s=v.sorted();return s[s.count/2]}
    mutating func feed(t:Double,left:Double?,right:Double?,reliable:Bool)->Action? {
        let prev=lastT;lastT=t
        guard reliable,let l=left,let r=right,l.isFinite,r.isFinite,l>=0,r>=0 else {
            if !fired {closedSince=nil}   // uncertainty is never closure evidence; after firing it also never reopens
            return nil
        }
        if let prev,t<=prev || t-prev>Self.maxGapS {if !fired {closedSince=nil}}
        if base.count<12 {if l>0,r>0 {base.append(l);baseR.append(r)};return nil}
        let lr=l/max(median(base),1e-9),rr=r/max(median(baseR),1e-9)
        if lr<Self.closeBelow && rr<Self.closeBelow {
            if closedSince==nil {closedSince=t}
            if !fired,t-closedSince!>=Self.holdS {fired=true;return .closedLong}
            return nil
        }
        if lr>Self.openAbove && rr>Self.openAbove {
            base.append(l);baseR.append(r)
            if base.count>121 {base.removeFirst();baseR.removeFirst()}
            closedSince=nil
            if fired {fired=false;return .reopened}
        }
        // One-eye closure or half-open: not a continuous both-eyes closure. Before firing, the 2 s must restart;
        // after firing, hold state (only a clean both-open sample reopens).
        if !fired {closedSince=nil}
        return nil
    }
}

/// Caller-side pause ownership for LongClosurePause. Pure so Tests/LongClosure covers the stop/epoch/file boundaries.
/// Ownership is claimed only when the player's playing state actually drops after our pause was sent (confirmed).
/// .reopened resumes confirmed ownership, and also a pause still in flight (explicitly: a late pause must not outlive
/// the reopen). retire() ends all ownership at every file boundary, blink stop and blink (re)start.
struct LongClosureOwnership {
    private(set) var owned = false
    private var pending = false
    mutating func retire() { owned = false; pending = false }
    /// true = caller sends pause. Only playing media is ever paused, so pre-paused media is never owned.
    mutating func closedLong(playing: Bool) -> Bool { guard playing else { return false }; pending = true; return true }
    mutating func playbackChanged(active: Bool) {
        if active { owned = false; pending = false }
        else if pending { pending = false; owned = true }
    }
    /// true = caller sends resume.
    mutating func reopened() -> Bool { guard owned || pending else { return false }; owned = false; pending = false; return true }
}

// The camera runs in a child process: the same gor executable with
// --camera-helper (no new SwiftPM target, G5 holds). Parent and helper
// exchange newline-delimited JSON on pipes: commands parent->helper on
// the child's stdin, events helper->parent on its stdout. Camera bytes
// never cross; only the typed readings below do, each carrying the
// consumer generation and ambient window id so a stale helper answer is
// rejected, never applied. Guaranteed camera-off comes from process
// exit releasing the device: on zero consumers the parent asks the
// helper to stop, and a stop not reported within 2 s is followed by
// SIGKILL (CameraHelperClient below, QuitChildKiller pattern). This is
// not proof every OS camera-service/driver hang clears the LED; that
// still needs real-device failure testing.
// Pure Foundation: compiled by the macOS app AND the Linux test driver
// (Tests/Harness/ScreenCamera/helper_link_test.py).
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

// 197i: output-side hold lock (gimbal), the final stage of the pose output
// chain. Python reference and measurement harness: tools/head_pose/pose_filter.py
// (HoldLock) + tools/head_pose/synth_tilt_hold_clip.py, rerun by
// Tests/HeadPose/test_hold_lock.py (24 measured configs + mutants; constants
// below pinned by text). gor.vr.poseHoldLock (default ON) removes the stage
// from the chain when OFF, byte-identical output. Pure Foundation: compiled
// by the macOS app and the Linux blink/camera test drivers.
//
// Two-state Schmitt, the house pattern of the proven 191a Z hysteresis:
// LOCKED holds the committed value (zero output jitter); TRACKING passes the
// chain output through untouched (zero added lag, zero steady-state offset).
// Release on the FIRST sample at least `band` from the committed value, so a
// real movement pays no latency; the cost is the sub-band displacement eaten
// at movement start (measured <= band, capped at 0.05 rad ~ 2.9 deg). The band
// is adaptive: max(floor, holdEnterK * EMA|per-sample delta| * sqrt(settle/dt)),
// capped - the sqrt term is the measured AR cadence factor (0.5 s wander is
// 2.6-2.8x mean|delta| * sqrt(0.5/dt) across 30/10 fps and sigma .01/.02/.05),
// so 3x wander holds at any cadence with one K. The EMA accepts only deltas
// below holdMadGate x the estimate, so a slow pan (a deliberate movement)
// cannot inflate the band (measured mutant: ungated EMA eats ~cap on a
// low-noise pan). Re-lock on displacement stability: output within half the
// band of a window anchor for holdSettleSeconds (a per-sample speed test
// cannot separate high noise from a slow pan: measured 30 fps noise speed
// ~0.4 rad/s > 0.1 rad/s pan).
struct PoseHoldLock {
    static let holdEnterK = 8.1
    static let holdEnterFloorRad = 0.010
    static let holdEnterFloorBox = 0.005
    static let holdSettleSeconds = 0.50
    static let holdNoiseTauSeconds = 0.6
    static let holdBandCapRad = 0.05
    static let holdBandCapBox = 0.025
    static let holdMadGate = 3.0

    private let floor: Double
    private let cap: Double
    private var committed: Double? = nil
    private var tracking = true
    private var mad: Double? = nil
    private var prev: Double? = nil
    private var tPrev: Double? = nil
    private var winVal: Double? = nil
    private var winT: Double? = nil
    private(set) var band: Double

    init(box: Bool) {
        floor = box ? Self.holdEnterFloorBox : Self.holdEnterFloorRad
        cap = box ? Self.holdBandCapBox : Self.holdBandCapRad
        band = floor
    }

    mutating func reset() { self = PoseHoldLock(box: cap == Self.holdBandCapBox) }

    mutating func filter(_ x: Double, t: Double) -> Double {
        guard let c0 = committed else {
            committed = x; prev = x; tPrev = t; winVal = x; winT = t
            return x
        }
        let dt = min(max(t - (tPrev ?? t), 1.0 / 240.0), 0.5)
        tPrev = t
        let d = abs(x - (prev ?? x))
        prev = x
        if mad == nil || d < Self.holdMadGate * (mad ?? 0) {
            let alpha = 1.0 - exp(-dt / Self.holdNoiseTauSeconds)
            mad = mad.map { $0 + alpha * (d - $0) } ?? d
        }
        if let mad {
            band = min(cap, max(floor, Self.holdEnterK * mad * sqrt(Self.holdSettleSeconds / dt)))
        }
        if tracking {
            committed = x
            if let wv = winVal, let wt = winT, abs(x - wv) < 0.5 * band {
                if t - wt >= Self.holdSettleSeconds {
                    tracking = false
                    committed = x
                }
            } else {
                winVal = x; winT = t
            }
        } else if abs(x - c0) >= band {
            tracking = true
            winVal = x; winT = t
            committed = x
        }
        return committed ?? x
    }
}

// The third camera control next to head motion and blink. Pure Foundation: compiled by the macOS app and by
// Tests/HeadPose/hand_gesture_test.py on Linux. Input: one CameraHelperIPC.HandPose per hand-worker frame (Vision
// VNDetectHumanHandPoseRequest, normalized bottom-left coordinates of the unmirrored camera picture). Output: player
// intents, applied by InputController through the keyboard's own paths (HeadTracker.feedHandFrame delivers them).
//   open palm held 0.8 s                 -> lock on / off (gesture mode; the controls show / hide with it)
//   thumb-index pinch, short and still   -> play / pause
//   pinch held + drag left / right       -> seek; the drag distance sets the speed (5 -> 30 s/s, then up to 120 s/s)
//   pinch held + drag up / down          -> volume, offset from the volume at the start of the drag
//   thumb-middle pinch held 0.5 s        -> 3D on / off (index finger straight; set hand-gestures-more, owner 18:46)
//   thumb-little pinch held 0.5 s        -> full screen on / off (index, middle, ring straight)
// Nothing but the palm acts while the lock is off, so ordinary hand movement in front of the camera does nothing.
// Pinch and palm are measured in hand lengths (wrist to middle-finger base): they do not depend on the distance to
// the camera. Drags are in frame units. The values are first values; HAND-GESTURE log lines carry what tuning needs.
enum HandJoint: Int, CaseIterable {
    case wrist, thumbCMC, thumbMP, thumbIP, thumbTip
    case indexMCP, indexPIP, indexDIP, indexTip
    case middleMCP, middlePIP, middleDIP, middleTip
    case ringMCP, ringPIP, ringDIP, ringTip
    case littleMCP, littlePIP, littleDIP, littleTip
}

enum HandDragAxis: Equatable { case seek, volume }

enum HandGestureEvent: Equatable {
    case lock(Bool)
    case playPause
    case dragBegan(HandDragAxis)
    case seek(Double)        // seconds, signed
    case volume(Double)      // offset (0...1 scale) from the volume at dragBegan(.volume)
    case dragEnded
    case toggle3D            // thumb-middle pinch held (set hand-gestures-more)
    case fullScreen          // thumb-little pinch held
}

struct HandGestureRecognizer {
    typealias Point = (x: Double, y: Double)
    static let pointConfidence = 0.3      // a joint below this is treated as not seen
    static let minHandScale = 0.02        // wrist to middle-finger base, frame units; a smaller hand is too far to read
    static let pinchOnRatio = 0.30        // thumb tip to index tip in hand lengths: a pinch starts below this ...
    static let pinchOffRatio = 0.45       // ... and ends above this (hysteresis: a trembling pinch never chatters)
    static let palmFingerReach = 1.25     // extended finger: tip this much farther from the wrist than its middle joint
    static let palmThumbAway = 0.5        // open palm: thumb tip at least half a hand length from the index base
    static let palmHoldSeconds = 0.8
    static let palmGraceSeconds = 0.3   // a reading flicker (thumb/finger dropouts at 5-10 fps) never restarts the hold
    static let palmReleaseSeconds = 0.4   // the palm must be gone this long before it can toggle again
    static let tapMaxSeconds = 0.45
    static let tapMaxTravel = 0.04        // frame units
    static let axisLockTravel = 0.05      // a drag becomes seek or volume after this much travel ...
    static let axisDominance = 1.5        // ... along the axis that leads by this factor
    static let seekDeadZone = 0.05
    static let seekStepSeconds = 0.25
    static let seekMaxRate = 120.0
    static let volumeGain = 1.5           // volume per frame unit of vertical drag
    static let gapResetSeconds = 0.35     // a longer camera gap ends a drag and forgets a pinch
    static let staleAgeSeconds = 0.3
    // Held pinches with another finger (set hand-gestures-more): a hold, not a tap, so a misread finger never switches
    // the 3D mode or the window by accident; it fires once per hold and needs a release before it can fire again.
    static let holdPinchSeconds = 0.5
    static let holdReleaseSeconds = 0.4
    static let holdIndexMargin = 0.15   // the index must be this much farther (hand lengths) than the held finger
    /// The helper's pixels are unmirrored: the user's hand moving to the user's right moves toward smaller image x.
    static let handXSign = -1.0

    private(set) var armed = false
    /// What the last frame measured, for the [HAND] log lines (set hand-gestures-log); never read by the policy.
    private(set) var reading = "none"
    private var lastT: Double?
    private var palmSince: Double?
    private var palmLastSeen: Double?
    private var palmMissSince: Double?
    private var palmLatched = false
    private var pinching = false
    private var pinchStart: (t: Double, x: Double, y: Double)?
    private var pinchTravel = 0.0
    private var axis: HandDragAxis?
    private var lastSeekStep = 0.0
    private var holdFinger: HandJoint?      // .middleTip or .littleTip while a held pinch is in progress
    private var holdSince = 0.0
    private var holdLastSeen = 0.0
    private var holdFired = false

    /// Seek speed in film seconds per second of hold for a signed horizontal drag (frame units).
    static func seekRate(_ dx: Double) -> Double {
        let a = abs(dx)
        if a < seekDeadZone { return 0 }
        let rate = a <= 0.15 ? 5 + (a - seekDeadZone) / 0.10 * 25 : min(seekMaxRate, 30 + (a - 0.15) / 0.15 * 90)
        return dx < 0 ? -rate : rate
    }

    static func distance(_ a: Point, _ b: Point) -> Double { hypot(a.x - b.x, a.y - b.y) }

    mutating func feed(t: Double, age: Double, pose: CameraHelperIPC.HandPose?) -> [HandGestureEvent] {
        var out: [HandGestureEvent] = []
        if let last = lastT, t - last > Self.gapResetSeconds { out += interrupt() }
        lastT = t
        guard let pose else { reading = "no-hand"; return out + lost(t) }
        guard age <= Self.staleAgeSeconds, pose.joints.count == HandJoint.allCases.count else {
            reading = "stale age_ms=\(Int(age * 1000)) joints=\(pose.joints.count)"; return out + lost(t)
        }
        func point(_ joint: HandJoint) -> Point? {
            let v = pose.joints[joint.rawValue]
            guard v.count == 3, v[2] >= Self.pointConfidence else { return nil }
            return (v[0], v[1])
        }
        guard let wrist = point(.wrist), let base = point(.middleMCP) else {
            reading = "no-wrist-or-base confidence=\(String(format: "%.2f", pose.confidence))"; return out + lost(t)
        }
        let scale = Self.distance(wrist, base)
        guard scale >= Self.minHandScale else { reading = "far scale=\(String(format: "%.3f", scale))"; return out + lost(t) }
        var pinchPoint: Point?
        var gapRatio = -1.0
        if let thumb = point(.thumbTip), let index = point(.indexTip) {
            let gap = Self.distance(thumb, index) / scale
            gapRatio = gap
            // A thumb-index pinch never starts during a held other-finger pinch (set hand-gestures-more).
            if gap < (pinching ? Self.pinchOffRatio : Self.pinchOnRatio), pinching || holdFinger == nil {
                pinchPoint = ((thumb.x + index.x) / 2, (thumb.y + index.y) / 2)
            }
        }
        if let m = pinchPoint, armed {
            palmSince = nil
            reading = "pinch scale=\(String(format: "%.3f", scale)) gap=\(String(format: "%.2f", gapRatio))"
            return out + pinchFrame(t: t, at: m)
        }
        if pinching { out += pinchReleased(t: t) }
        if armed {
            let (held, gaps) = otherPinch(point, scale: scale, indexGap: gapRatio)
            if let held {
                palmSince = nil
                if holdFinger != held { holdFinger = held; holdSince = t; holdFired = false }
                holdLastSeen = t
                reading = "hold finger=\(held == .middleTip ? "middle" : "little") \(gaps) index=\(String(format: "%.2f", gapRatio)) held_ms=\(Int((t - holdSince) * 1000))"
                if !holdFired, t - holdSince >= Self.holdPinchSeconds {
                    holdFired = true
                    out.append(held == .middleTip ? .toggle3D : .fullScreen)
                }
                return out
            }
            if holdFinger != nil, t - holdLastSeen >= Self.holdReleaseSeconds { holdFinger = nil; holdFired = false }
        }
        let fingers: [(HandJoint, HandJoint)] = [(.indexPIP, .indexTip), (.middlePIP, .middleTip), (.ringPIP, .ringTip), (.littlePIP, .littleTip)]
        let extendedCount = fingers.filter { pair in
            guard let pip = point(pair.0), let tip = point(pair.1) else { return false }
            return Self.distance(wrist, tip) > Self.palmFingerReach * Self.distance(wrist, pip)
        }.count
        let extended = extendedCount == fingers.count
        var thumbAway = false
        if let thumb = point(.thumbTip), let indexBase = point(.indexMCP) {
            thumbAway = Self.distance(thumb, indexBase) > Self.palmThumbAway * scale
        }
        reading = "scale=\(String(format: "%.3f", scale)) gap=\(String(format: "%.2f", gapRatio)) fingers=\(extendedCount)/\(fingers.count) thumbAway=\(thumbAway) pinch=\(pinchPoint != nil)"
        if extended, thumbAway, pinchPoint == nil {
            palmLastSeen = t
            palmMissSince = nil
            if palmSince == nil { palmSince = t }
            if !palmLatched, let since = palmSince, t - since >= Self.palmHoldSeconds {
                palmLatched = true
                armed.toggle()
                out.append(.lock(armed))
            }
        } else {
            // Owner 2026-12-08 02:42 ("hand gestures algilamasi yavas, cogu zaman algilamiyor"): at 5-10 hand
            // frames a second the thumb/finger reading flickers between frames (log: fingers 4/4 -> 0/4 -> 4/4,
            // thumbAway false/true); resetting palmSince on every flicker made the 0.8 s hold almost unreachable.
            // A miss only counts after palmGraceSeconds of continuous misses.
            if palmMissSince == nil { palmMissSince = t }
            if let miss = palmMissSince, t - miss >= Self.palmGraceSeconds {
                releasePalm(t)
                palmMissSince = nil
            }
        }
        return out
    }

    /// The held other-finger pinch this frame shows, if any: thumb tip within a pinch of the middle or little tip (the
    /// nearer wins; the finger already held keeps the release threshold), with the index finger not pinching and
    /// clearly farther than the held finger (set spine-ink: owner 19:10 found the middle hold hard; log 18:57 showed
    /// the index at 0.46-0.63 hand lengths during a middle hold, at the old 0.45 cut-off).
    private func otherPinch(_ point: (HandJoint) -> Point?, scale: Double, indexGap: Double) -> (HandJoint?, String) {
        guard let thumb = point(.thumbTip) else { return (nil, "no-thumb") }
        var best: (joint: HandJoint, gap: Double)?
        var gaps = ""
        for tip in [HandJoint.middleTip, .littleTip] {
            guard let p = point(tip) else { gaps += "\(tip == .middleTip ? "middle" : "little")=- "; continue }
            let g = Self.distance(thumb, p) / scale
            gaps += "\(tip == .middleTip ? "middle" : "little")=\(String(format: "%.2f", g)) "
            let limit = holdFinger == tip ? Self.pinchOffRatio : Self.pinchOnRatio
            if g < limit, g < (best?.gap ?? .infinity) { best = (tip, g) }
        }
        guard let held = best, indexGap >= Self.pinchOnRatio, indexGap >= held.gap + Self.holdIndexMargin else { return (nil, gaps) }
        return (held.joint, gaps)
    }

    private mutating func lost(_ t: Double) -> [HandGestureEvent] {
        releasePalm(t)
        return interrupt()
    }

    private mutating func releasePalm(_ t: Double) {
        palmSince = nil
        palmMissSince = nil
        if palmLatched, let seen = palmLastSeen, t - seen >= Self.palmReleaseSeconds { palmLatched = false }
    }

    private mutating func interrupt() -> [HandGestureEvent] {
        let dragging = axis != nil
        pinching = false; pinchStart = nil; axis = nil; pinchTravel = 0
        holdFinger = nil; holdFired = false
        return dragging ? [.dragEnded] : []
    }

    private mutating func pinchFrame(t: Double, at m: Point) -> [HandGestureEvent] {
        guard pinching, let start = pinchStart else {
            pinching = true; pinchStart = (t, m.x, m.y); axis = nil; pinchTravel = 0
            return []
        }
        let dx = Self.handXSign * (m.x - start.x), dy = m.y - start.y
        pinchTravel = max(pinchTravel, hypot(dx, dy))
        var out: [HandGestureEvent] = []
        if axis == nil, max(abs(dx), abs(dy)) >= Self.axisLockTravel {
            if abs(dx) >= Self.axisDominance * abs(dy) { axis = .seek } else if abs(dy) >= Self.axisDominance * abs(dx) { axis = .volume }
            if let chosen = axis { out.append(.dragBegan(chosen)); lastSeekStep = t }
        }
        switch axis {
        case .seek?:
            if t - lastSeekStep >= Self.seekStepSeconds {
                let step = Self.seekRate(dx) * (t - lastSeekStep)
                lastSeekStep = t
                if step != 0 { out.append(.seek(step)) }
            }
        case .volume?:
            out.append(.volume(Self.volumeGain * dy))
        case nil:
            break
        }
        return out
    }

    private mutating func pinchReleased(t: Double) -> [HandGestureEvent] {
        let tap = axis == nil && pinchTravel < Self.tapMaxTravel && (pinchStart.map { t - $0.t <= Self.tapMaxSeconds } ?? false)
        let ended = interrupt()
        return tap ? [.playPause] : ended
    }
}

// MARK: - Pose192d.swift

///192d D2. Pixel coordinates preserve Euclidean distance under in-plane roll.
/// Calibrated f_px and anatomical IPD affect metric distance only; their ratio
/// cancels for relative zoom. No focal length or physical IPD is guessed.
struct PupilDistanceScale {
    private var referenceSpans:[String:Double]=[:], lastRelative=0.0
    mutating func reset() { referenceSpans=[:];lastRelative=0 }
    mutating func recenter() { reset() }
    var hasPupilReference:Bool {referenceSpans["pupil"] != nil}
    struct Sample {
        let relative: Double
        let millimetres: Double?
        let usedPupils: Bool
    }
    mutating func sample(left:(Double,Double)?,right:(Double,Double)?,yaw:Double,
                         fallbackWidth:Double,focalPixels:Double?=nil,ipdMM:Double?=nil,landmarkKind:String="pupil") -> Sample {
        if landmarkKind != "pupil",hasPupilReference {
            return Sample(relative:lastRelative,millimetres:nil,usedPupils:false)
        }
        let cy=abs(cos(yaw))
        var span:Double?
        if let a=left,let b=right,cy>Double.ulpOfOne.squareRoot() {
            let d=hypot(a.0-b.0,a.1-b.1)/cy
            if d.isFinite && d>0 {span=d}
        }
        if let span {
            // A pupil centre and an eye-outline centre are different sensors.
            // Match each sensor's first reference to the current distance, never
            // reuse a pupil baseline for an outline or mixed anatomical pair.
            if referenceSpans[landmarkKind]==nil {referenceSpans[landmarkKind]=span/(1+lastRelative)}
            lastRelative=span/(referenceSpans[landmarkKind] ?? span)-1
            let mm:Double?
            if let f=focalPixels,let ipd=ipdMM,f>0,ipd>0 {mm=f*ipd/span} else {mm=nil}
            return Sample(relative:lastRelative,millimetres:mm,usedPupils:true)
        }
        // An axis-aligned detector box changes width during roll and pitch.
        // Missing paired landmarks are missing distance evidence: hold, never
        // manufacture approach/retreat from the box. The box still drives x/y.
        _=fallbackWidth
        return Sample(relative:lastRelative,millimetres:nil,usedPupils:false)
    }
}

/// Reuses the shipped blink detector's0.65 open ratio, bilateral and immediate.
/// Missing/closed geometry cannot update pose or teach a distance reference.
struct PoseEyeMeasurementGate {
    private var left:[Double]=[],right:[Double]=[]
    mutating func accept(_ apertures:[Double])->Bool {
        guard apertures.count==2,apertures.allSatisfy({$0.isFinite && $0>0}) else{return false}
        if !left.isEmpty {
            let l=left.sorted()[left.count*3/4],r=right.sorted()[right.count*3/4]
            guard apertures[0]>=0.65*l,apertures[1]>=0.65*r else{return false}
        }
        left.append(apertures[0]);right.append(apertures[1])
        if left.count>121 {left.removeFirst();right.removeFirst()}
        return true
    }
}

///192d D1 continuous backlash followed by one exact critically damped step.
/// Noise bands and fixed taus are explicit measured inputs, never mode switches.
struct PoseBacklashFollow {
    let bands:[Double],taus:[Double]
    private var held:[Double]?,position:[Double]?,velocity:[Double]
    private var previousTime:Double?
    init(bands:[Double],taus:[Double]) {
        precondition(bands.count==taus.count && !bands.isEmpty)
        precondition(bands.allSatisfy{$0.isFinite && $0>=0} && taus.allSatisfy{$0.isFinite && $0>0})
        self.bands=bands;self.taus=taus;velocity=Array(repeating:0,count:bands.count)
    }
    mutating func hold(at t:Double) {if previousTime != nil {previousTime=t};velocity=Array(repeating:0,count:bands.count)}
    mutating func reset() {held=nil;position=nil;previousTime=nil;velocity=Array(repeating:0,count:bands.count)}
    mutating func accept(_ filtered:[Double],at t:Double,heldChannels:Set<Int>=[])->[Double] {
        guard filtered.count==bands.count,filtered.allSatisfy({$0.isFinite}),t.isFinite else {return position ?? Array(repeating:0,count:bands.count)}
        guard var target=held,var x=position,let pt=previousTime else {held=filtered;position=filtered;previousTime=t;return filtered}
        guard t>pt else {return x}
        let dt=t-pt
        for i in x.indices {
            if heldChannels.contains(i) {velocity[i]=0;continue}
            let e=filtered[i]-target[i]
            target[i]+=(e<0 ? -1:1)*max(0,abs(e)-bands[i])
            let omega=1/taus[i],d=x[i]-target[i],c=velocity[i]+omega*d,decay=exp(-omega*dt)
            x[i]=target[i]+(d+c*dt)*decay
            velocity[i]=(velocity[i]-omega*c*dt)*decay
        }
        held=target;position=x;previousTime=t;return x
    }
}

/// Startup noise estimate from33 filtered samples (same25% variance uncertainty
/// sample budget as the former estimator). Detrend each channel before measuring
/// its robust MAD envelope, so a slow coherent lean is not learned as noise.
/// Provisional online calibration, not a labeled owner still-head segment.
struct PoseNoiseCalibration {
    private var samples:[[Double]]=[]
    private(set) var bands:[Double]?
    mutating func interrupt() {if bands==nil {samples=[]}}
    mutating func observe(_ x:[Double]) {
        guard bands==nil,x.count==6,x.allSatisfy({$0.isFinite}) else{return}
        samples.append(x);guard samples.count==33 else{return}
        func median(_ a:[Double])->Double {let b=a.sorted();return b[b.count/2]}
        bands=(0..<6).map {j in
            let ys=samples.map{$0[j]},mid=16.0
            let mean=ys.reduce(0,+)/33
            let slope=ys.enumerated().reduce(0.0){$0+(Double($1.offset)-mid)*($1.element-mean)}/2992
            let residual=ys.enumerated().map{$0.element-mean-slope*(Double($0.offset)-mid)}
            let m=median(residual)
            return 3*median(residual.map{abs($0-m)})/0.6744897501960817
        }
    }
}

/// Dimensionless anatomy consistency, not motion rejection. The shipped33sample
/// statistical budget and3MAD envelope learn ratios that uniform scaling cannot change.
private struct PoseDistanceRatioCalibration {
    private var samples:[[Double]]=[]
    private var centres:[Double]?,bands:[Double]?
    var calibrated:Bool {centres != nil}
    mutating func accept(pupils:[Double],eyeGeometry:[Double],eyeWidths:[Double],yaw:Double,pitch:Double)->Bool {
        guard pupils.count==4,eyeGeometry.count==4,eyeWidths.count==2,
              (pupils+eyeGeometry+eyeWidths).allSatisfy({$0.isFinite}),eyeWidths.allSatisfy({$0>0}) else {return false}
        let width=(eyeWidths[0]+eyeWidths[1])/2
        let ratios=[hypot(pupils[2]-pupils[0],pupils[3]-pupils[1])/width,
                    hypot(eyeGeometry[2]-eyeGeometry[0],eyeGeometry[3]-eyeGeometry[1])/width]
        guard ratios.allSatisfy({$0.isFinite && $0>0}) else{return false}
        // Orthographic projection of a rigid face plane has singular values1
        // and |normal.z|. A ratio of two planar lengths can change only within
        // [ratio*s,ratio/s]. Roll and uniform real distance scaling cancel.
        let foreshortening=abs(cos(yaw)*cos(pitch))
        guard foreshortening.isFinite,foreshortening>Double.ulpOfOne.squareRoot() else{return false}
        let bounds: [Double] = ratios.flatMap { ratio -> [Double] in
            [ratio * foreshortening, ratio / foreshortening]
        }
        if let centres, let bands {
            return (0..<2).allSatisfy { j -> Bool in
                let lowerIndex: Int = j * 2
                let upperIndex: Int = lowerIndex + 1
                let lowerLimit: Double = centres[lowerIndex] - bands[lowerIndex]
                let upperLimit: Double = centres[upperIndex] + bands[upperIndex]
                let reachesLower: Bool = bounds[upperIndex] >= lowerLimit
                return reachesLower && bounds[lowerIndex] <= upperLimit
            }
        }
        samples.append(bounds)
        if samples.count==33 {
            func median(_ xs:[Double])->Double {xs.sorted()[xs.count/2]}
            centres=(0..<4).map{j in median(samples.map{$0[j]})}
            bands=(0..<4).map{j in let c=centres![j];return max(3*median(samples.map{abs($0[j]-c)})/0.6744897501960817,abs(c)*Double.ulpOfOne.squareRoot())}
        }
        return true
    }
}

/// Pupil and outline-centre routes retain independent anatomy calibrations,
/// just as PupilDistanceScale retains independent references for these sensors.
struct PoseDistanceConsistency {
    private var pupil=PoseDistanceRatioCalibration(),eye=PoseDistanceRatioCalibration()
    var calibrated:Bool {pupil.calibrated || eye.calibrated}
    func ready(for kind:String)->Bool {kind=="pupil" ? pupil.calibrated:(kind=="eye" && eye.calibrated)}
    mutating func accept(pupils:[Double],eyeGeometry:[Double],eyeWidths:[Double],yaw:Double,pitch:Double,landmarkKind:String="pupil")->Bool {
        if landmarkKind=="pupil" {return pupil.accept(pupils:pupils,eyeGeometry:eyeGeometry,eyeWidths:eyeWidths,yaw:yaw,pitch:pitch)}
        if landmarkKind=="eye" {return eye.accept(pupils:pupils,eyeGeometry:eyeGeometry,eyeWidths:eyeWidths,yaw:yaw,pitch:pitch)}
        return false
    }
}

// MARK: - PoseFrameQuality.swift

/// Bounded7x7 face samples plus6x3 eye samples. No pixels leave this function.
/// Vision boxes have Y-up coordinates; BGRA rows are Y-down.
enum PoseFrameQuality {
    static func measure(_ buffer:CVPixelBuffer,face:CGRect,eyes:[CGPoint])->(mean:Double,contrast:Double,clipped:Double)? {
        guard CVPixelBufferGetPixelFormatType(buffer)==kCVPixelFormatType_32BGRA else{return nil}
        CVPixelBufferLockBaseAddress(buffer,.readOnly)
        defer{CVPixelBufferUnlockBaseAddress(buffer,.readOnly)}
        guard let base=CVPixelBufferGetBaseAddress(buffer) else{return nil}
        let w=CVPixelBufferGetWidth(buffer),h=CVPixelBufferGetHeight(buffer),stride=CVPixelBufferGetBytesPerRow(buffer)
        guard w>0,h>0,stride>=w*4 else{return nil}
        let ptr=base.assumingMemoryBound(to:UInt8.self)
        func luma(_ x:Double,_ y:Double)->Double {
            guard x.isFinite,y.isFinite else{return 0}
            let px=min(w-1,Int(max(0,min(1,x))*Double(w))),py=min(h-1,Int(max(0,min(1,1-y))*Double(h)))
            let i=py*stride+px*4
            return 0.114*Double(ptr[i])+0.587*Double(ptr[i+1])+0.299*Double(ptr[i+2])
        }
        var values:[Double]=[],eyeValues:[Double]=[]
        for y in 0..<7 {for x in 0..<7 {
            values.append(luma(Double(face.minX)+Double(face.width)*(Double(x)+0.5)/7,Double(face.minY)+Double(face.height)*(Double(y)+0.5)/7))
        }}
        for eye in eyes {for y in -1...1 {for x in -2...2 {
            eyeValues.append(luma(Double(eye.x)+Double(x)*Double(face.width)*0.025,Double(eye.y)+Double(y)*Double(face.height)*0.025))
        }}}
        let mean=values.reduce(0,+)/Double(values.count)
        let variance=values.reduce(0){$0+($1-mean)*($1-mean)}/Double(values.count)
        let clips=(eyeValues.isEmpty ? values:eyeValues).filter{$0>=245}.count
        return (mean,sqrt(variance),Double(clips)/Double(max(1,eyeValues.isEmpty ? values.count:eyeValues.count)))
    }
}

// MARK: - PoseMeasurementValidity.swift

/// Structural invalidity is independent of lighting or a confidence threshold.
/// Semantic conditions (dark room, hand, glare) require measured frame evidence.
enum PoseMeasurementValidity {
    /// Rectangle pose has measured angles/box but makes no pupil, gaze or eyelid claim.
    static func rectangleReason(faceCount:Int,angles:[Double],box:CGRect)->Int {
        guard faceCount==1 else {return 1}
        guard angles.count==3 else {return 2}
        guard angles.allSatisfy({$0.isFinite}),box.minX.isFinite,box.minY.isFinite,
              box.width.isFinite,box.height.isFinite,box.width>0,box.height>0 else {return 3}
        return 0
    }
    //0 valid structure;1 missing/ambiguous face;2 absent landmarks/pose;3 nonfinite.
    static func reason(faceCount:Int,landmarkFaceCount:Int,angles:[Double],box:CGRect,
                       pupils:[Double],landmarkConfidence:Double)->Int {
        guard faceCount==1,landmarkFaceCount==1 else{return 1}
        guard angles.count==3,pupils.count==4 else{return 2}
        guard angles.allSatisfy({$0.isFinite}),pupils.allSatisfy({$0.isFinite}),
              landmarkConfidence.isFinite,landmarkConfidence>0,
              box.minX.isFinite,box.minY.isFinite,box.width.isFinite,box.height.isFinite,
              box.width>0,box.height>0 else{return 3}
        return 0
    }
}
