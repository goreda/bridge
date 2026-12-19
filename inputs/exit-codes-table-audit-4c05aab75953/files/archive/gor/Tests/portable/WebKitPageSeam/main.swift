// portable/main.swift
// WebKitPageSeam portable check: admission-gate contract (cap 2, refuse-not-park, generation-change cancel, stale-ticket release safety) of WebKitFetchGate + WebKitPageFetchError extracted verbatim from the real Media/MagnetBrowser.swift by run.sh. Linux headless; not native, no product code.
// Uses: Foundation
// Engine: none
import Foundation

var bad = 0, n = 0
func check(_ ok: Bool, _ what: String) { n += 1; if !ok { bad += 1; print("MISMATCH", what) } }

// error surface: exactly the six typed failures the seam contract names
let errs: [WebKitPageFetchError] = [.busy, .challengeSeen, .httpOrNetwork, .requestFormat, .cancelled, .timeout]
check(errs.count == 6, "six typed errors")

let g = WebKitFetchGate()
let t1 = g.admit(), t2 = g.admit()
check(t1 != nil && t2 != nil, "first two admitted")
check(g.admit() == nil, "third refused, not parked")
if let t1 { check(g.valid(t1), "live ticket valid") }

// release re-opens a slot
if let t1 { g.release(t1) }
check(g.admit() != nil, "release re-opens a slot")

// generation change: every outstanding ticket dies, admission resets
g.cancelAll()
if let t2 { check(!g.valid(t2), "cancelAll kills outstanding tickets") }
let u1 = g.admit(), u2 = g.admit()
check(u1 != nil && u2 != nil, "admission resets after cancelAll")
check(g.admit() == nil, "cap still 2 after cancelAll")
if let t2, let u1 { check(t2.generation != u1.generation, "generation bump observable") }

// a stale release must not steal a slot from the new generation
if let t2 { g.release(t2) }
check(g.admit() == nil, "stale release does not free a new-generation slot")
if let u1 { g.release(u1) }
check(g.admit() != nil, "live release frees a slot")

print("cases \(n) mismatches \(bad)")
exit(bad == 0 ? 0 : 1)
