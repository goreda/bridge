// Camera/Eyes.swift
// Eye tracking: binocular gaze displacement, blink episodes and the overlay gaze crosshair.
// Uses: Foundation, AppKit, Camera, UI
// Engine: none
import Foundation
import AppKit

// MARK: - BinocularGaze.swift

/// Camera-local binocular pupil displacement. This is NOT a screen gaze point.
/// Only paired pupils inside measured eye outlines can supply a sample.
struct BinocularGazeSample {
    let t:Double,x:Double,y:Double,yaw:Double,pitch:Double,roll:Double,span:Double,cx:Double,cy:Double
    init(t:Double,x:Double,y:Double,yaw:Double,pitch:Double,roll:Double=0,span:Double=1,cx:Double=0,cy:Double=0) {
        self.t=t;self.x=x;self.y=y;self.yaw=yaw;self.pitch=pitch;self.roll=roll
        self.span=span;self.cx=cx;self.cy=cy
    }
    static func measure(t:Double,pupils:[Double],eyes:[Double],widths:[Double],apertures:[Double],yaw:Double,pitch:Double,roll:Double=0)->Self? {
        guard pupils.count==4,eyes.count==4,widths.count==2,apertures.count==2,
              ([t,yaw,pitch,roll]+pupils+eyes+widths+apertures).allSatisfy({$0.isFinite}),
              widths.allSatisfy({$0>2}),apertures.allSatisfy({$0>0.10}) else{return nil}
        let dx=eyes[2]-eyes[0],dy=eyes[3]-eyes[1],span=hypot(dx,dy)
        guard span>2 else{return nil}
        let ax=dx/span,ay=dy/span
        var xs:[Double]=[],ys:[Double]=[]
        for i in 0..<2 {
            let px=pupils[i*2]-eyes[i*2],py=pupils[i*2+1]-eyes[i*2+1]
            let x=(px*ax+py*ay)/widths[i],y=(-px*ay+py*ax)/widths[i]
            guard abs(x)<0.6,abs(y)<0.35 else{return nil}
            xs.append(x);ys.append(y)
        }
        return Self(t:t,x:(xs[0]+xs[1])/2,y:(ys[0]+ys[1])/2,yaw:yaw,pitch:pitch,roll:roll,span:span,cx:(eyes[0]+eyes[2])/2,cy:(eyes[1]+eyes[3])/2)
    }
}

/// Five measured screen targets fit an affine local mapping. It is an estimate,
/// valid for the calibrated window geometry and nearby head orientation only.
/// No eye/head substitution, fixed sensitivity, persisted biometric data or cursor control.
struct BinocularGazeCalibration {
    static let targets:[CGPoint]=[CGPoint(x:0.5,y:0.5),CGPoint(x:0.2,y:0.25),CGPoint(x:0.8,y:0.75),CGPoint(x:0.2,y:0.75),CGPoint(x:0.8,y:0.25)]
    enum State:Equatable {case off,calibrating(Int),tracking,failed}
    private(set) var state:State = .off
    private var rows:[(Double,Double)]=[],batch:[BinocularGazeSample]=[]
    private var entered:Double?,lastT:Double?,anchor:BinocularGazeSample?
    // Set menus-soft-gaze: the measured sample interval (EMA) and the rate-aware limits derived from it; see feed.
    private var interval=0.1,rejectedSince:Double?
    private(set) var lastReject=""
    // Set overlay-follow-pip-gaze (owner 2026-12-04 22:26: "kalibrasyon denedim. birkaç defa olmadı. retry diyor"; log 22:20: all
    // five targets captured, then state=failed). One target off by more than 0.12 of the window made the whole calibration fail and
    // the owner had to start again. Now the target with the largest error is measured again (the same "Look + n/5" step), up to
    // three times, and the fit is retried with the new value; the 0.12 tolerance, the targets and the fit are unchanged.
    private var remeasuring=false,retries=0
    private(set) var lastResiduals:[Double]=[],worstTarget:Int?
    var frameInterval:Double {interval}
    var staleAfter:Double {min(0.75,max(0.2,2.5*interval))}
    var needed:Int {max(6,min(12,Int(1.2/max(interval,0.001))))}
    var collected:Int {batch.count}
    private var cx:[Double]=[],cy:[Double]=[]
    mutating func start(){self=Self();state = .calibrating(0)}
    mutating func stop(){self=Self()}
    mutating func feed(_ sample:BinocularGazeSample?,now:Double)->CGPoint? {
        // Set menus-soft-gaze (owner 2026-12-04 22:00: "Look + 1/5 diyor ama bir şey olduğu yok"; log 21:39: 4-8 valid samples
        // a second, state calibrating(0) for 40 s). The model was written for the in-process landmark pass at camera rate (about
        // 30 Hz): a 0.2 s gap, or one invalid frame, threw the batch away and restarted the 0.7 s acquisition. The helper's
        // landmark pass delivers about 6 Hz, so almost every gap was over 0.2 s and no target ever completed. Same design, rate
        // aware: a gap or an isolated invalid frame is stale only after max(0.2 s, 2.5 sample intervals) (at most 0.75 s); a target
        // still needs 1.2 s of samples and as many samples as that span holds at the measured rate (12 at 30 Hz, as before; never
        // fewer than 6). Before the first target is captured, a head that moved after the click is re-anchored after 1 s of
        // rejections instead of being rejected for ever. The 5 targets, the median and the fit are unchanged.
        guard let s=sample else {
            if let lastT, now-lastT<staleAfter {lastReject="invalid-frame";return nil}
            batch=[];entered=nil;lastReject="no-sample";return nil
        }
        guard now.isFinite,lastT==nil || s.t>lastT! else{return nil}
        if let lastT {interval=interval*0.8+min(1,s.t-lastT)*0.2}
        lastT=s.t
        guard now-s.t>=0,now-s.t<staleAfter else{batch=[];entered=nil;lastReject="stale";return nil}
        if anchor==nil {anchor=s}
        guard let a=anchor,abs(s.yaw-a.yaw)<0.15,abs(s.pitch-a.pitch)<0.15,
              abs(s.roll-a.roll)<0.15,a.span>0,abs(s.span/a.span-1)<0.12,
              hypot(s.cx-a.cx,s.cy-a.cy)/a.span<0.25 else{
            batch=[];entered=nil;lastReject="head-moved"
            if rows.isEmpty {
                if rejectedSince==nil {rejectedSince=now}
                if now-(rejectedSince ?? now)>1.0 {anchor=s;rejectedSince=nil;lastReject="re-anchored"}
            }
            return nil
        }
        rejectedSince=nil
        switch state {
        case .calibrating(let index):
            if entered==nil {entered=now}
            guard now-(entered ?? now)>0.7 else{lastReject="acquiring";return nil} // target acquisition, not training data
            batch.append(s)
            guard batch.count>=needed,now-(entered ?? now)>1.2 else{lastReject="collecting";return nil}
            lastReject=""
            func median(_ a:[Double])->Double {let b=a.sorted();return b[b.count/2]}
            let value=(median(batch.map{$0.x}),median(batch.map{$0.y}))
            if index<rows.count {rows[index]=value} else {rows.append(value)}
            batch=[];entered=nil
            if !remeasuring && index+1<Self.targets.count {state = .calibrating(index+1);return nil}
            let ok=fit()
            let errs=lastResiduals.map{String(format:"%.3f",$0)}.joined(separator:",")
            if ok {
                state = .tracking
                print("[GAZE] fit ok residuals=\(errs) remeasured=\(retries)")
            } else if retries<3,let w=worstTarget {
                retries+=1;remeasuring=true;state = .calibrating(w)
                print("[GAZE] fit miss residuals=\(errs) limit=0.12 remeasure target=\(w+1) retry=\(retries)/3")
            } else {
                state = .failed
                print("[GAZE] fit failed residuals=\(errs) retries=\(retries) worst=\(worstTarget.map{String($0+1)} ?? "degenerate")")
            }
            return nil
        case .tracking:
            guard cx.count==3,cy.count==3 else{return nil}
            let x=cx[0]+cx[1]*s.x+cx[2]*s.y,y=cy[0]+cy[1]*s.x+cy[2]*s.y
            guard x.isFinite,y.isFinite,x>=0,x<=1,y>=0,y<=1 else{return nil}
            return CGPoint(x:x,y:y)
        default:return nil
        }
    }
    private mutating func fit()->Bool {
        guard rows.count==Self.targets.count else{return false}
        var a=[[Double]](repeating:[Double](repeating:0,count:5),count:3)
        for (i,row) in rows.enumerated() {
            let v=[1.0,row.0,row.1],p=Self.targets[i]
            for r in 0..<3 {for c in 0..<3 {a[r][c]+=v[r]*v[c]};a[r][3]+=v[r]*Double(p.x);a[r][4]+=v[r]*Double(p.y)}
        }
        for k in 0..<3 {
            let pivot=(k..<3).max(by:{abs(a[$0][k])<abs(a[$1][k])})!
            guard abs(a[pivot][k])>1e-6 else{lastResiduals=[];worstTarget=nil;return false}
            a.swapAt(k,pivot);let d=a[k][k];for c in k..<5 {a[k][c]/=d}
            for r in 0..<3 where r != k {let m=a[r][k];for c in k..<5 {a[r][c]-=m*a[k][c]}}
        }
        cx=a.map{$0[3]};cy=a.map{$0[4]}
        var errs:[Double]=[]
        for (i,row) in rows.enumerated() {
            let p=Self.targets[i],x=cx[0]+cx[1]*row.0+cx[2]*row.1,y=cy[0]+cy[1]*row.0+cy[2]*row.1
            errs.append(hypot(x-Double(p.x),y-Double(p.y)))
        }
        lastResiduals=errs
        worstTarget=errs.indices.max(by:{errs[$0]<errs[$1]})
        guard errs.allSatisfy({$0<0.12}) else{cx=[];cy=[];return false}
        return true
    }
}

// MARK: - BlinkEpisodes.swift

// MARK: - Blink episode bookkeeping (pure, no Vision/AppKit/clock)

struct BlinkEpisodeTracker {
    struct Event {
        let end: String            // "reopened" or "abandoned" (closed longer than abandonS)
        let t0: Double
        let t1: Double?            // time of the reopening sample; nil when abandoned
        let durS: Double           // first closed sample -> reopening sample (or last sample when abandoned)
        let closedSpanS: Double    // first -> last closed sample
        let nClosed: Int           // closed samples inside the episode
        let minRatio: Double
        let maxGapS: Double        // largest gap between consecutive USABLE samples, from the one before the first closed sample to the reopening one
        let unusableInside: Int    // unusable samples (no eyes / yaw over limit) seen while the episode was open
        let tBefore: Double?       // time of the last usable (open) sample before the first closed one; nil if none
        let baselineYoung: Bool    // fewer than youngBaseline usable samples had been seen before the episode started
        /// Duration alone: reopen within 0.10...0.40 s of the first closed sample (literature range for a spontaneous blink).
        let inBlinkRange: Bool
        /// The cadence could see the shape: enough closed samples, no gap above maxGapS, no unusable sample inside.
        var sampledWell: Bool { nClosed >= BlinkEpisodeTracker.minClosedSamples && maxGapS <= BlinkEpisodeTracker.maxGapLimitS && unusableInside == 0 }
        /// Quality only, never a detection verdict: duration in range AND sampled well AND baseline not young.
        var qualityOK: Bool { end == "reopened" && inBlinkRange && sampledWell && !baselineYoung }
    }

    static let abandonS = 0.6          // PROVISIONAL
    static let maxGapLimitS = 0.05     // PROVISIONAL: half of the shortest 100 ms blink
    static let minClosedSamples = 3    // PROVISIONAL
    static let youngBaseline = 10      // PROVISIONAL: usable samples before the open baseline counts as established

    private var usableSeen = 0
    private var prevUsableT: Double? = nil
    private var t0: Double? = nil
    private var lastClosedT = 0.0
    private var n = 0
    private var minR = 1.0
    private var maxGap = 0.0
    private var unusable = 0
    private var youngAtStart = true
    private var abandoned = false
    private var tBeforeStart: Double? = nil

    mutating func reset() { self = BlinkEpisodeTracker() }

    /// Feed one sample. `ratio` and `closing` are nil together when the sample is unusable. Returns whether a new
    /// episode started on this sample and the finished event, if this sample ended one.
    mutating func feed(t: Double, ratio: Double?, closing: Bool?) -> (started: Bool, event: Event?) {
        guard let r = ratio, let c = closing else {
            if t0 != nil { unusable += 1 }
            return (false, nil)
        }
        let gap = prevUsableT.map { t - $0 } ?? 0
        let prevT = prevUsableT
        prevUsableT = t
        usableSeen += 1
        if c {
            if abandoned { return (false, nil) }          // long closure: wait for a reopen
            var started = false
            if t0 == nil {
                t0 = t; tBeforeStart = prevT; n = 0; minR = r; maxGap = gap; unusable = 0; youngAtStart = (usableSeen - 1) < Self.youngBaseline; started = true
            }
            n += 1; minR = min(minR, r); lastClosedT = t; maxGap = max(maxGap, gap)
            if let s = t0, t - s > Self.abandonS {
                let e = makeEvent(end: "abandoned", t1: nil, now: t)
                t0 = nil; abandoned = true
                return (started, e)
            }
            return (started, nil)
        }
        if abandoned { abandoned = false; return (false, nil) }
        guard let s = t0 else { return (false, nil) }
        maxGap = max(maxGap, gap)
        let e = makeEvent(end: "reopened", t1: t, now: t)
        _ = s; t0 = nil
        return (false, e)
    }

    private func makeEvent(end: String, t1: Double?, now: Double) -> Event {
        let s = t0 ?? now
        let dur = (t1 ?? now) - s
        return Event(end: end, t0: s, t1: t1, durS: dur, closedSpanS: lastClosedT - s, nClosed: n, minRatio: minR,
                     maxGapS: maxGap, unusableInside: unusable, tBefore: tBeforeStart, baselineYoung: youngAtStart,
                     inBlinkRange: dur >= 0.10 && dur <= 0.40)
    }
}

// ---------------------------------------------------------------------------------------------------------------
// Blink recognizer (pure). Turns one finished episode into a detection, aware of the sampling cadence. It binds no
// command. Every number is either the literature blink range already used above or a PROVISIONAL hypothesis; none is
// validated on a real recording, so a detection here is "the provisional rule fired", not a measured accuracy.
struct BlinkDetection {
    enum Kind: String {
        case confirmed = "confirmed"   // >= 2 closed samples, nothing unusable inside, baseline established, duration compatible
        case possible = "possible"     // compatible duration but a single closed sample, an unusable sample inside or a young baseline
        case held = "held"             // eye stayed closed past the blink range (>= 2 closed samples): an eye closure, not a blink
    }
    let kind: Kind
    let t0: Double
    let durMinS: Double                // conservative bound: point samples alone prove no continuous duration
    let durMaxS: Double                // longest it can have been (previous open sample -> reopening sample)
    let nClosed: Int
    let minRatio: Double
}

enum BlinkRecognizer {
    static let blinkMinS = 0.10        // literature range, same as BlinkEpisodeTracker.Event.inBlinkRange
    static let blinkMaxS = 0.40
    static let maxConfirmedGapS = 0.15 // provisional upper bound; sparse episodes remain possible, never confirmed
    static let minClosedForConfirmed = 2   // PROVISIONAL: one dipping sample cannot be told from landmark jitter

    /// Cadence-aware PROVISIONAL rule. Closed-span continuity is a heuristic, not a physical lower bound:
    /// an unseen reopening may occur between point samples. durMinS remains zero. The enum name
    /// confirmed means only that this stricter heuristic fired, never validated camera ground truth.
    static func classify(_ e: BlinkEpisodeTracker.Event) -> BlinkDetection? {
        if e.end == "abandoned" {
            guard e.nClosed >= minClosedForConfirmed, e.unusableInside == 0, !e.baselineYoung, e.maxGapS <= maxConfirmedGapS else { return nil }
            return BlinkDetection(kind: .held, t0: e.t0, durMinS: 0, durMaxS: e.durS, nClosed: e.nClosed, minRatio: e.minRatio)
        }
        guard let t1 = e.t1 else { return nil }
        let dMin = e.closedSpanS
        let dMax = e.tBefore.map { t1 - $0 } ?? e.durS
        guard dMin <= blinkMaxS, dMax >= blinkMinS else { return nil }
        let sure = e.nClosed >= minClosedForConfirmed && e.unusableInside == 0 && !e.baselineYoung
            && e.maxGapS <= maxConfirmedGapS && dMin >= blinkMinS && dMax <= blinkMaxS
        return BlinkDetection(kind: sure ? .confirmed : .possible, t0: e.t0, durMinS: 0, durMaxS: dMax, nClosed: e.nClosed, minRatio: e.minRatio)
    }
}

// MARK: - GazeCrosshairController.swift

/// Overlay gaze borrows head/blink/ambient frames; it never owns camera hardware.
/// Closing, hiding or losing active use clears its callback and timer.
final class GazeCrosshairController {
    private weak var view:NSView?
    private weak var marker:CATextLayer?
    private var status:CATextLayer?
    private var timer:Timer?
    private var model=BinocularGazeCalibration()
    private var point:CGPoint?
    private var lastFrame=0.0
    private var geometry=CGRect.zero
    private func screenGeometry(_ view:NSView)->CGRect {view.window?.convertToScreen(view.convert(view.bounds,to:nil)) ?? view.bounds}
    // ThreeDCornerTuneView.shared is the sole gaze consumer of the single callback slot.
    private var ownsCamera=false
    private(set) var hitFrame=CGRect.zero
    var active:Bool {ownsCamera}

    func bind(view:NSView,marker:CATextLayer) {
        self.view=view;self.marker=marker
        if status?.superlayer !== view.layer {
            status?.removeFromSuperlayer()
            let text=CATextLayer();text.font=PhotonFont.ctFace();text.fontSize=PhotonFont.chromeSize
            text.foregroundColor=NSColor.white.cgColor;text.alignmentMode = .center
            text.contentsScale=view.window?.backingScaleFactor ?? 2
            view.layer?.addSublayer(text);status=text
        }
        render()
    }
    // Set chrome-ink-surround (owner 2026-12-04 20:38: clicking the centre crosshair used to run the multi-step "look at this
    // corner" calibration and then followed the gaze; it no longer works). Gaze samples come only from the landmark (pupil)
    // pass, and the camera helper ran that pass only while Blink was on (currentHelperConfig: blink = blinkLogEnabled), so with
    // head tracking alone every calibration target waited for a sample that never came. While the crosshair runs it asks the
    // tracker for that pass (HeadTracker.gazeLandmarksRequested); blink commands stay bound to Blink. With no face camera at all
    // (head tracking, blink and hand gestures off, or only the ambient light reading) a click says so instead of doing nothing.
    // The whole chain logs as [GAZE] in gor_direct.log.
    private var notice:String?
    private var ownsGazeLeg=false   // set eye-soft-crop: camera owner 5 held by this controller
    private var geometryAwaySince:Double?   // set transition-findings: tracking fit held while the window geometry is away
    private var pendingGeometry:CGRect?     // set jsonl-crop-fence: a new geometry during calibration, restart after 0.5 s on it
    private var pendingSince=0.0
    private var mappedTo:CGRect?            // set jsonl-crop-fence: the live geometry the calibrated fit is mapped to (logged once each)
    /// Set jsonl-crop-fence: a fraction of the calibrated rectangle -> the same screen point as a fraction of the live rectangle.
    private func mapToLive(_ p:CGPoint,live:CGRect)->CGPoint {
        guard live.width>0,live.height>0,geometry.width>0,geometry.height>0 else {return p}
        let sx:CGFloat=geometry.minX+p.x*geometry.width
        let sy:CGFloat=geometry.minY+p.y*geometry.height
        let x:CGFloat=(sx-live.minX)/live.width
        let y:CGFloat=(sy-live.minY)/live.height
        return CGPoint(x:x,y:y)
    }
    private var noticeUntil=0.0
    private var samples=0,validSamples=0,lastReport=0.0,lastState=""
    func toggle() {
        if ownsCamera {print("[GAZE] stop reason=click");stop();return}
        guard let view, view.window != nil, !view.isHiddenOrHasHiddenAncestor, NSApp.isActive else {
            print("[GAZE] click ignored reason=view-hidden-or-app-inactive");return
        }
        // Set eye-soft-crop (owner 2026-12-04 23:15: "eğer cross hair i açmışsam ve kalibrasyon için tıklamışsam eye track için özel bir
        // yoldan gözü track etmeye başlasın kamera blinker ı aktive etmeden. tıkladığımızda kapansın"). The crosshair no longer borrows
        // head tracking's or blink's camera: a click opens its own camera leg (owner 5, beside head 1, blink 2, ambient 3, hand 4) and
        // the landmark pass (gazeLandmarksRequested; blink commands stay bound to Blink), the next click closes both.
        guard VR180Controller.blinkCameraAllowed else {print("[GAZE] click ignored reason=camera-not-allowed (automated run)");return}
        let shared=HeadTracker.shared.isRequested && HeadTracker.shared.gazeFramesAvailable
        HeadTracker.shared.start(owner:5);ownsGazeLeg=true
        print("[GAZE] own camera leg start owner=5 sharedWithOthers=\(shared) consumers=\(HeadTracker.shared.traceConsumers.consumers) running=\(HeadTracker.shared.isRunning)")
        geometry=screenGeometry(view);point=nil;model.start();ownsCamera=true
        samples=0;validSamples=0;lastReport=CACurrentMediaTime();lastState=""
        HeadTracker.shared.gazeLandmarksRequested=true
        print("[GAZE] start running=\(HeadTracker.shared.isRunning) landmarks=requested geometry=\(Int(geometry.width))x\(Int(geometry.height))")
        HeadTracker.shared.onGazeUpdate = { [weak self] sample in
            guard let self,self.ownsCamera else{return}
            let now=CACurrentMediaTime();self.lastFrame=now
            self.samples+=1;if sample != nil {self.validSamples+=1}
            self.point=self.model.feed(sample,now:now);self.render()
        }
        timer=Timer.scheduledTimer(withTimeInterval:0.1,repeats:true) { [weak self] _ in
            guard let self else{return}
            guard let view=self.view, view.window != nil, !view.isHiddenOrHasHiddenAncestor, NSApp.isActive, HeadTracker.shared.isRequested else {print("[GAZE] stop reason=view-or-camera-gone");self.stop();return}
            let now=CACurrentMediaTime()
            // Set menus-soft-gaze: stale after the model's rate-aware limit, not a fixed 0.2 s (the landmark pass runs near 6 Hz).
            if now-self.lastFrame>self.model.staleAfter {self.point=nil;_=self.model.feed(nil,now:now)}
            if now-self.lastReport>=1 {
                print("[GAZE] 1s samples=\(self.samples) valid=\(self.validSamples) state=\(self.model.state) batch=\(self.model.collected)/\(self.model.needed) interval=\(String(format:"%.3f",self.model.frameInterval)) stale=\(String(format:"%.2f",self.model.staleAfter)) last=\(self.model.lastReject) running=\(HeadTracker.shared.isRunning)")
                self.samples=0;self.validSamples=0;self.lastReport=now
            }
            self.render()
        }
        render()
    }
    func stop() {
        timer?.invalidate();timer=nil
        if ownsCamera {HeadTracker.shared.onGazeUpdate=nil;HeadTracker.shared.gazeLandmarksRequested=false;print("[GAZE] stopped state=\(model.state)")}
        if ownsGazeLeg {ownsGazeLeg=false;HeadTracker.shared.stop(owner:5);print("[GAZE] own camera leg stop owner=5 consumers=\(HeadTracker.shared.traceConsumers.consumers)")}
        ownsCamera=false;point=nil;geometryAwaySince=nil;pendingGeometry=nil;mappedTo=nil;model.stop();render()
    }
    private func render() {
        guard let view,let marker else{return}
        // Set transition-findings (owner 2026-12-05 16:54, log 16:36: the gaze was tracking; 3D off refit the window and
        // "[GAZE] state=calibrating(0)" followed with no start line: this check restarted the calibration in silence). Screen
        // coordinates learned in another geometry are still not reused, as designed; a geometry that comes back is the same
        // geometry. While tracking, a changed window holds the fit and hides the point; back to the calibrated geometry it goes
        // on, still different after 2 s the calibration starts again. Every hold and restart is logged.
        // Set jsonl-crop-fence (owner 2026-12-05 17:36, log 17:27: tracking, then 3D in fullscreen+PiP; the 2 s hold ended in a
        // restart and the PiP move to the corner restarted the calibration about 40 times, one per animation frame). The eyes look
        // at the SCREEN: a calibration maps the eye to a screen point, and the window rectangle only says where that point is in the
        // view. So a learned fit is kept for every window geometry: the model's point is a fraction of the calibrated rectangle,
        // turned into a screen point and back into a fraction of the live rectangle (outside the window = no marker). Calibration
        // targets are shown in the live view, so a calibration that is running restarts once the window has kept one geometry for
        // 0.5 s (not on every frame of a move). Every mapping change and restart is logged.
        let live:CGRect=screenGeometry(view)
        if ownsCamera, live != geometry {
            let now:Double=CACurrentMediaTime()
            if case .calibrating = model.state {
                if pendingGeometry != live {pendingGeometry=live;pendingSince=now}
                else if now-pendingSince>=0.5 {
                    print("[GAZE] restart reason=geometry-during-calibration from=\(geometry) to=\(live)")
                    geometry=live;point=nil;pendingGeometry=nil;model.start()
                }
            } else if model.state == .tracking {
                if mappedTo != live {mappedTo=live;print("[GAZE] window geometry changed while tracking: calibrated fit kept, mapped from=\(geometry) to=\(live)")}
            } else {
                geometry=live;pendingGeometry=nil
            }
        } else if ownsCamera {
            pendingGeometry=nil
            if mappedTo != nil {mappedTo=nil;print("[GAZE] window back on the calibrated geometry")}
        }
        let pos:CGPoint,message:String,visible:Bool
        switch model.state {
        case .off:pos=CGPoint(x:0.5,y:0.5);message="";visible=true
        case .calibrating(let i):
            pos=BinocularGazeCalibration.targets[i];visible=true
            message="Look + \(i+1)/5"
        case .tracking:
            // Set jsonl-crop-fence: the point in the live window (see the geometry mapping above).
            let mapped:CGPoint?=point.map { mapToLive($0,live:live) }
            let inside:Bool=mapped.map { $0.x>=0 && $0.x<=1 && $0.y>=0 && $0.y<=1 } ?? false
            pos=mapped ?? CGPoint(x:0.5,y:0.5);visible=inside
            message=visible ? "Gaze":"Hold still"
        case .failed:
            pos=CGPoint(x:0.5,y:0.5);visible=true;message="Retry +"
        }
        let stateName="\(model.state)"
        if ownsCamera && stateName != lastState {lastState=stateName;print("[GAZE] state=\(stateName) point=\(point.map { String(format:"%.2f,%.2f",$0.x,$0.y) } ?? "none")")}
        let w=PhotonFont.chromeCharW,h=PhotonFont.chromeLineH
        hitFrame=CGRect(x:pos.x*view.bounds.width-w/2,y:pos.y*view.bounds.height-h/2,width:w,height:h)
        CATransaction.begin();CATransaction.setDisableActions(true)
        // Set chrome-ink-surround (owner 20:38: the crosshair shows only half with a heavy font, whole only on hover): the "+"
        // layer was one default-instance cell wide and cut the wider driven glyph; it now reaches right to the widest driven
        // instance. The hit area and the glyph's anchor stay the cell, as designed.
        marker.frame=CGRect(x:hitFrame.minX,y:hitFrame.minY,width:max(w,PhotonFont.chromeInkTextW(for:"+")),height:h);marker.isHidden = !visible
        let noticeText=notice.flatMap { CACurrentMediaTime()<noticeUntil ? $0:nil }
        if noticeText == nil {notice=nil}
        let text=noticeText ?? (ownsCamera && !HeadTracker.shared.isRunning ? "Camera...":message)
        status?.string=text
        let statusScale=min(1,max(0,view.bounds.width-8)/max(1,PhotonFont.chromeInkTextW(for:text)))
        status?.fontSize=PhotonFont.chromeSize*statusScale
        status?.frame=CGRect(x:0,y:max(0,view.bounds.height*0.08),width:view.bounds.width,height:h*statusScale)
        status?.isHidden=text.isEmpty
        CATransaction.commit()
    }
}
