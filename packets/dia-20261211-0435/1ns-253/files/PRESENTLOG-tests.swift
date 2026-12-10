// 1ns-253 (CALLER-video, the [gorav] present line) tests. Fragment: append to
// the GorAVMetalPresenter test target. Counting runner assumed. 13 top-level
// check statements, no loop, so the run must print ALL_CHECKS_PASS n=13.
// Pure only: no Metal, no AppKit, no window, no GPU.

let zero = MetalPresenterLogLine.line(uploads: 0, visibleUploads: 0, noPixels: 0,
                                      drawableNilPresents: 0, uploadRejections: 0, ticketRefusals: 0)
let some = MetalPresenterLogLine.line(uploads: 120, visibleUploads: 118, noPixels: 2,
                                      drawableNilPresents: 3, uploadRejections: 4, ticketRefusals: 5)

// V1 the prefix the diag bundle greps for, byte for byte
check(zero.hasPrefix("[gorav] present "), "V1 prefix is [gorav] present ")

// V2 frames handed to the GPU are in the line
check(some.contains("uploads=120"), "V2 uploads carried")

// V3 frames that actually reached the screen are in the line
check(some.contains("visible=118"), "V3 visibleUploads carried")

// V4 frames with no pixels are reported, never hidden
check(some.contains("noPixels=2"), "V4 noPixels carried")

// V5 occluded or minimised presents are reported as their own field
check(some.contains("drawableNil=3"), "V5 drawableNilPresents carried")

// V6 typed upload rejections are reported as their own field
check(some.contains("uploadRejections=4"), "V6 uploadRejections carried")

// V7 ticket refusals are reported as their own field
check(some.contains("ticketRefusals=5"), "V7 ticketRefusals carried")

// V8 one line, never a record split across lines
check(!some.contains("\n"), "V8 single-line invariant")

// V9 the first frame of a session always emits, so silence is never the start state
var cadence = PresentLogCadence()
let first = cadence.line(atPTS: 0.0, uploads: 1, visibleUploads: 1, noPixels: 0,
                         drawableNilPresents: 0, uploadRejections: 0, ticketRefusals: 0)
check(first != nil && first == MetalPresenterLogLine.line(uploads: 1, visibleUploads: 1, noPixels: 0,
                                                          drawableNilPresents: 0, uploadRejections: 0, ticketRefusals: 0),
      "V9 first frame emits")

// V10 inside the one-second window nothing is printed, so a 60 fps path does not flood the bundle
check(cadence.line(atPTS: 0.5, uploads: 30, visibleUploads: 30, noPixels: 0,
                   drawableNilPresents: 0, uploadRejections: 0, ticketRefusals: 0) == nil,
      "V10 no line inside the window")

// V11 at exactly one second the line comes back, so the interval is inclusive and not open
check(cadence.line(atPTS: 1.0, uploads: 60, visibleUploads: 60, noPixels: 0,
                   drawableNilPresents: 0, uploadRejections: 0, ticketRefusals: 0) != nil,
      "V11 line at the interval boundary")

// V12 a backwards frame time is a seek and re-opens the log, so the new position is visible
var seekCadence = PresentLogCadence()
_ = seekCadence.line(atPTS: 100.0, uploads: 1, visibleUploads: 1, noPixels: 0,
                     drawableNilPresents: 0, uploadRejections: 0, ticketRefusals: 0)
check(seekCadence.line(atPTS: 12.0, uploads: 2, visibleUploads: 2, noPixels: 0,
                       drawableNilPresents: 0, uploadRejections: 0, ticketRefusals: 0) != nil,
      "V12 seek re-opens the log")

// V13 the same counters produce the same line, so two bundles can be compared field for field
check(MetalPresenterLogLine.line(uploads: 7, visibleUploads: 6, noPixels: 1,
                                 drawableNilPresents: 0, uploadRejections: 0, ticketRefusals: 0)
      == MetalPresenterLogLine.line(uploads: 7, visibleUploads: 6, noPixels: 1,
                                    drawableNilPresents: 0, uploadRejections: 0, ticketRefusals: 0),
      "V13 formatting is deterministic")
