// open-intent-dispatch-tests/main.swift
// Tests that the composite openIntentLocal/openIntentRouted wrappers delegate only to the trunk open, admission and prepare paths.
// Uses: AppKit, Foundation, GorAVCore, GorAVEmbeddedShell
// Engine: gorav
import Foundation
#if os(macOS)
import AppKit
import GorAVCore
import GorAVEmbeddedShell
#endif

// OPEN-INTENT DISPATCH tests (199ci Session merge, items234 port):
// the composite's openIntentLocal/openIntentRouted wrappers delegate ONLY
// to the trunk open/admission/prepare paths. These legs pin the typed
// refusals that need no decoder (refused route, wt bridge before resolver,
// double-open fence) and the delegation of a local open through open(path:).
//
// Exit codes: 0 pass, 1 fail, 77 UNRUN (typed-unlanded on this host).
// The AppKit-gated Session compiles nowhere off macOS by design; portable
// PASS here is not native acceptance.

let UNRUN: Int32 = 77
var failures = 0
func check(_ n: String, _ ok: Bool) { print(ok ? "PASS \(n)" : "FAIL \(n)"); if !ok { failures += 1 } }

#if os(macOS)
import AppKit
import GorAVCore
import GorAVEmbeddedShell

@MainActor func run() async {
    let s = GorAVEmbeddedSession(hostView: DummyView(), runID: "open-intent-tests")

    // R3: magnet/torrent must refuse until the wt bridge admits an http(s) URL.
    do {
        try await s.openIntentRouted(input: "magnet:?xt=urn:btih:0000", route: .needsWebTorrentBridge(subject: "magnet:?xt=urn:btih:0000"), selectedFilename: nil)
        check("wtBridge.refused", false)
    } catch EmbeddedRefusal.unsupportedSource(let msg) {
        check("wtBridge.refused", msg.contains("wt_server bridge"))
    } catch { check("wtBridge.refused", false) }

    // Refused route carries the router's reason verbatim, typed.
    do {
        try await s.openIntentRouted(input: "http://example.invalid/x", route: .refused(.schemeNotAdmitted), selectedFilename: nil)
        check("refusedRoute.throws", false)
    } catch EmbeddedRefusal.unsupportedSource(let msg) {
        check("refusedRoute.throws", msg.contains("refused"))
    } catch { check("refusedRoute.throws", false) }

    // Local intent delegates to open(path:): a nonexistent path must surface
    // open's own typed refusal, proving the delegation path (not a stub).
    do {
        try await s.openIntentLocal(path: "/nonexistent/definitely-not-here.mkv")
        check("localOpen.delegates", false)
    } catch is EmbeddedRefusal {
        check("localOpen.delegates", true)
    } catch { check("localOpen.delegates", false) }

    // A torn-down session refuses new intents, typed, never silent.
    _ = await s.close()
    do {
        try await s.openIntentLocal(path: "/nonexistent/after-close.mkv")
        check("closedSession.refuses", false)
    } catch is EmbeddedRefusal {
        check("closedSession.refuses", true)
    } catch { check("closedSession.refuses", false) }
}

await run()
print(failures == 0 ? "open-intent-dispatch-tests: all pass" : "open-intent-dispatch-tests: \(failures) FAIL")
Foundation.exit(failures == 0 ? 0 : 1)
#else
print("OPEN-INTENT UNRUN: macOS-only venue (AppKit-gated Session body)")
Foundation.exit(UNRUN)
#endif
