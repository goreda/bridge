// Sources/hosttransform-policy-tests/main.swift  (exit 0 = all pass)
// Uses: GorAVPlaybackCore (HostGeometryPolicy, HostTransform, effectiveVideoRect)
// Layer: L2
//
// G-042 (docs/BACKLOG-gorav.tsv:25) acceptance for the decision layer over the
// host transform. Every geometric claim is checked against the real
// effectiveVideoRect in HostTransform.swift, not against a copy of its math, so
// a policy value that looks right but lands the frame elsewhere fails here.
import GorAVPlaybackCore
#if canImport(Glibc)
import Glibc
#else
import Darwin
#endif

var failures = 0
var checks = 0
func check(_ n: String, _ ok: Bool) { checks += 1; print(ok ? "PASS \(n)" : "FAIL \(n)"); if !ok { failures += 1 } }
func near(_ a: Double, _ b: Double, _ eps: Double = 1e-9) -> Bool { abs(a - b) <= eps }
func T(_ x: Double, _ y: Double, _ z: Double) -> HostTransform { HostTransform(panX: x, panY: y, log2Zoom: z)! }
func tok(_ s: String) -> ModeToken { ModeToken(s)! }

// P1: the default mode is the identity transform, which is what the renderer
// draws today (FitID.fit pinned at MetalRenderer.swift:1765 and :2240).
let fit = try! HostGeometryPolicy.baseTransform(mode: .fit, frameW: 640, frameH: 360, drawableW: 640, drawableH: 480)
check("P1 fit mode is the identity transform", fit == HostTransform.identity && fit == HostGeometryPolicy.reset)

// P2/P3: fill on a 16:9 frame in a 4:3 drawable zooms by log2(4/3) and the rect covers the drawable.
let fillL = try! HostGeometryPolicy.fillLog2Zoom(frameW: 640, frameH: 360, drawableW: 640, drawableH: 480)
check("P2 fill needs log2(4/3) stops here", near(fillL, log2(4.0 / 3.0), 1e-12))
let fillT = try! HostGeometryPolicy.baseTransform(mode: .fill, frameW: 640, frameH: 360, drawableW: 640, drawableH: 480)
let fillRect = effectiveVideoRect(drawableW: 640, drawableH: 480, frameW: 640, frameH: 360, fillT)!
check("P3 fill rect covers the drawable", fillRect.w >= 640 - 1e-9 && fillRect.h >= 480 - 1e-9 && near(fillRect.w, 640 * 4.0 / 3.0, 1e-9) && near(fillRect.h, 480, 1e-9))
check("P4 fill rect is centred", near(fillRect.x + fillRect.w / 2, 320, 1e-9) && near(fillRect.y + fillRect.h / 2, 240, 1e-9))

// P5/P6: the stop count depends on the aspect mismatch, not on frame size.
let fill1080 = try! HostGeometryPolicy.fillLog2Zoom(frameW: 1920, frameH: 1080, drawableW: 640, drawableH: 480)
check("P5 fill stops depend on aspect, not on frame size", near(fill1080, fillL, 1e-12))
check("P6 fill equals fit when the aspects match", try! HostGeometryPolicy.fillLog2Zoom(frameW: 1280, frameH: 720, drawableW: 640, drawableH: 360) == 0)

// P7: stretch is refused, never turned into a fit.
var stretchRefusal: HostGeometryRefusal?
do { _ = try HostGeometryPolicy.baseTransform(mode: .stretch, frameW: 640, frameH: 360, drawableW: 640, drawableH: 480) } catch let e { stretchRefusal = e as? HostGeometryRefusal }
check("P7 stretch is a typed refusal", stretchRefusal == .stretchIsNotATransform)

// P8: an extreme aspect that needs more than the zoom range is refused, not clamped.
var extremeRefusal: HostGeometryRefusal?
do { _ = try HostGeometryPolicy.baseTransform(mode: .fill, frameW: 1, frameH: 100000, drawableW: 100000, drawableH: 1) } catch let e { extremeRefusal = e as? HostGeometryRefusal }
var extremeOK = false
if case .fillNeedsMoreThanZoomRange(let needed, let limit)? = extremeRefusal { extremeOK = needed > limit && limit == HostTransform.maxAbsLog2Zoom }
check("P8 fill past the zoom range is refused with its number", extremeOK)

// P9: a degenerate dimension is refused with the field that was wrong.
var zeroField: HostGeometryRefusal?
do { _ = try HostGeometryPolicy.baseTransform(mode: .fit, frameW: 0, frameH: 360, drawableW: 640, drawableH: 480) } catch let e { zeroField = e as? HostGeometryRefusal }
check("P9 zero frame width is refused with its field", zeroField == .nonPositiveDimension(field: .frameWidth, value: 0))

// P10-P12: zooming about the right edge holds that edge still: at 2x from fit the
// right edge of the image stays on the right edge of the drawable.
let edgeZoom = try! HostGeometryPolicy.zoomed(HostTransform.identity, steps: 4, anchorX: 1.0, anchorY: 0.5, frameW: 640, frameH: 360, drawableW: 640, drawableH: 480)
let edgeRect = effectiveVideoRect(drawableW: 640, drawableH: 480, frameW: 640, frameH: 360, edgeZoom)!
check("P10 four steps double the zoom", near(edgeZoom.zoom, 2, 1e-12))
check("P11 right-edge anchor keeps the right edge on the drawable edge", near(edgeRect.x + edgeRect.w, 640, 1e-9))
check("P12 right-edge anchor moves the centre by half a drawable", near(edgeZoom.panX, -0.5, 1e-12) && near(edgeZoom.panY, 0, 1e-12))

// P13: a centre anchor leaves the pan alone.
let centreZoom = try! HostGeometryPolicy.zoomed(HostTransform.identity, steps: 4, anchorX: 0.5, anchorY: 0.5, frameW: 640, frameH: 360, drawableW: 640, drawableH: 480)
check("P13 centre anchor keeps pan at zero", near(centreZoom.panX, 0, 1e-12) && near(centreZoom.panY, 0, 1e-12) && near(centreZoom.log2Zoom, 1, 1e-12))

// P14: zero steps return the transform unchanged, whatever the anchor.
let before = T(0.1, -0.2, 0.5)
let same = try! HostGeometryPolicy.zoomed(before, steps: 0, anchorX: 0.0, anchorY: 1.0, frameW: 640, frameH: 360, drawableW: 640, drawableH: 480)
check("P14 zero steps change nothing", same == before)

// P15: a step past the range is refused, not clamped to the limit.
var rangeRefusal: HostGeometryRefusal?
do { _ = try HostGeometryPolicy.zoomed(T(0, 0, HostTransform.maxAbsLog2Zoom), steps: 1, anchorX: 0.5, anchorY: 0.5, frameW: 640, frameH: 360, drawableW: 640, drawableH: 480) } catch let e { rangeRefusal = e as? HostGeometryRefusal }
check("P15 a step past the zoom range is refused", rangeRefusal == .zoomWouldLeaveRange(requestedLog2Zoom: HostTransform.maxAbsLog2Zoom + HostGeometryPolicy.zoomStepLog2, limit: HostTransform.maxAbsLog2Zoom))

// P16/P17: an anchor outside the drawable, or not a number, is refused.
var outside: HostGeometryRefusal?
do { _ = try HostGeometryPolicy.zoomed(HostTransform.identity, steps: 1, anchorX: 1.5, anchorY: 0.5, frameW: 640, frameH: 360, drawableW: 640, drawableH: 480) } catch let e { outside = e as? HostGeometryRefusal }
var nanAnchor: HostGeometryRefusal?
do { _ = try HostGeometryPolicy.zoomed(HostTransform.identity, steps: 1, anchorX: .nan, anchorY: 0.5, frameW: 640, frameH: 360, drawableW: 640, drawableH: 480) } catch let e { nanAnchor = e as? HostGeometryRefusal }
check("P16 anchor outside the drawable is refused", outside == .anchorOutsideDrawable(x: 1.5, y: 0.5))
check("P17 a non-finite anchor is refused", nanAnchor == .anchorNotFinite)

// P18/P19: at fit zoom the pan limit is zero on both axes, so a pan request
// before any zoom cannot move the picture. This is the default-behaviour guard.
let fitLimits = try! HostGeometryPolicy.panLimits(HostTransform.identity, frameW: 640, frameH: 360, drawableW: 640, drawableH: 480)
let panAtFit = try! HostGeometryPolicy.clampedPan(T(1, 1, 0), frameW: 640, frameH: 360, drawableW: 640, drawableH: 480)
check("P18 pan limit at fit zoom is zero", fitLimits.x == 0 && fitLimits.y == 0)
check("P19 a pan request at fit zoom is a no-op", panAtFit == HostTransform.identity)

// P20-P23: at fill zoom the horizontal overflow is pannable and the vertical is not.
let fillLimits = try! HostGeometryPolicy.panLimits(fillT, frameW: 640, frameH: 360, drawableW: 640, drawableH: 480)
check("P20 fill pan limit is the overflow, per axis", near(fillLimits.x, (640 * 4.0 / 3.0 - 640) / 1280, 1e-9) && fillLimits.y == 0)
let overPan = try! HostGeometryPolicy.clampedPan(T(1, 1, fillT.log2Zoom), frameW: 640, frameH: 360, drawableW: 640, drawableH: 480)
let overRect = effectiveVideoRect(drawableW: 640, drawableH: 480, frameW: 640, frameH: 360, overPan)!
check("P21 a pan past the edge is trimmed to the edge", near(overPan.panX, fillLimits.x, 1e-12) && overPan.panY == 0)
check("P22 the trimmed rect keeps its left edge on the drawable edge", near(overRect.x, 0, 1e-9))
check("P23 the trimmed rect still covers the drawable", overRect.w >= 640 - 1e-9 && overRect.h >= 480 - 1e-9)

// P24: a pan inside the limit is returned untouched.
let inside = T(0.1, 0, fillT.log2Zoom)
check("P24 a pan inside the limit is unchanged", try! HostGeometryPolicy.clampedPan(inside, frameW: 640, frameH: 360, drawableW: 640, drawableH: 480) == inside)

// P25: reset is identity.
check("P25 reset is the identity transform", HostGeometryPolicy.reset == HostTransform.identity)

// P26/P27: the mode round-trips through the token gor sends in setFit, and
// carries the same FitID the renderer uses.
check("P26 tokens round-trip", HostFitMode(token: tok("fill")) == .fill && HostFitMode(token: tok("fit")) == .fit && HostFitMode(token: tok("stretch")) == .stretch && HostFitMode(token: tok("zoom")) == nil)
check("P27 the mode carries the same FitID the renderer uses", HostFitMode.fill.fitID == FrameUniformABI.FitID.fill && HostFitMode.stretch.fitID == .stretch && HostFitMode.fit.fitID == .fit && HostFitMode.fill.modeToken == tok("fill"))

print(failures == 0 ? "HOSTGEOM_POLICY_PASS pass=\(checks) fail=0" : "HOSTGEOM_POLICY_FAIL pass=\(checks - failures) fail=\(failures)")
exit(failures == 0 ? 0 : 1)
