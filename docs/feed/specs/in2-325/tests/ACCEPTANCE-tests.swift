// Acceptance for this card: a link whose components cannot be parsed is refused at routing,
// instead of being handed on to the engine as a direct remote.
import Foundation
import GorAVCore

var checks = 0
var fails = 0

func check(_ name: String, _ ok: Bool) {
    checks += 1
    if ok {
        print("PASS \(name)")
    } else {
        fails += 1
        print("FAIL \(name)")
    }
}

// 1. Admitted by scheme, but the components do not parse (an invalid percent escape makes the
//    parser return nothing). The router must refuse it and say it could not be parsed; on the
//    base this link is routed on as a direct remote.
let broken = "https://media.example.com/%zz"
check("unparseable-link-is-refused", OpenURLRouter.route(broken) == .refused(.unparseable))

// 2. A well-formed admitted link still routes as a direct remote, seekable, unchanged.
if case .directRemote(let id, let seekable) = OpenURLRouter.route("https://media.example.com/a/b.mp4") {
    check("direct-remote-unchanged", id == "https://media.example.com/a/b.mp4" && seekable)
} else {
    check("direct-remote-unchanged", false)
}

// 3. A .torrent path still goes to the bridge, with the link as its subject.
if case .needsWebTorrentBridge(let subject) = OpenURLRouter.route("https://media.example.com/a/b.torrent") {
    check("torrent-bridge-unchanged", subject == "https://media.example.com/a/b.torrent")
} else {
    check("torrent-bridge-unchanged", false)
}

// 4. An empty link is still refused as unparseable.
check("empty-link-is-refused", OpenURLRouter.route("") == .refused(.unparseable))

if checks == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
if fails == 0 {
    print("ALL_CHECKS_PASS n=\(checks)")
    exit(0)
}
print("CHECKS_FAILED n=\(checks) fails=\(fails)")
exit(1)
