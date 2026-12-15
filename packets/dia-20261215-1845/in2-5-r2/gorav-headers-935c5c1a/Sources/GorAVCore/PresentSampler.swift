// PresentSampler.swift (in2-56, backlog G-003, M1a counter 2). Pure, Foundation only.
// One latency sample per accepted present, and the heartbeat line built from them.
//
// Rule: noteSubmit(issued:completed:) adds one sample to a P95Window with
//   duration  = completed - issued   (seconds)
//   timestamp = completed            (seconds; the moment the present finished)
// so the 10 s window, the nearest-rank p95 and the exact-age-10 s expiry are the
// formatter's own (GorAVLogLines.P95Window). A sample whose duration is negative or
// not finite, or whose completed time is not finite, is not added and is counted in
// droppedCount (P95Window does the dropping and counting).
// heartbeatLine(now:) is GorAVLogLines.presentLine on that window: nil when no
// sample is inside the window.
// Memory: samples are kept until expire(now:) is called; the caller should call it
// now and then (once per heartbeat is enough).
