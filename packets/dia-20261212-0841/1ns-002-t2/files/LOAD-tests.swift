import Foundation
import GorAVPlaybackCore

// 1ns-002 (a .idx load that silently accepted a broken line says what it refused and why).
// Sixteen checks executed, no loop, ALL_CHECKS_PASS n=16.

enum IdxRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func decoder() -> LabVobSubDecoder {
        LabVobSubDecoder(reader: { _, _ in [UInt8](repeating: 0, count: 1) }, subSize: 1 << 20)
    }

    static let header = "VobSub index file, v7 (do not modify this line)\n"
    static let size = "size: 720x480\n"
    static let palette = "palette: 000000, ffffff, 00ff00, 0000ff\n"
    static func ts(_ t: String, _ pos: String) -> String { "timestamp: \(t), filepos: \(pos)\n" }

    static func main() {
        // A a file with one good and one broken timestamp line loads, keeps one entry, and names the broken line
        let dA = decoder()
        let textA = header + size + palette + ts("00:00:01:000", "000000000") + "timestamp: nonsense\n"
        var aOK = false
        if case .loaded(let report) = dA.loadIdxReporting(textA) {
            aOK = report.entries == 1 && dA.entryCount == 1 && report.refused.count == 1
            if case .timestamp(let line, _) = report.refused[0] { aOK = aOK && line == 5 }
        }
        check(aOK, "A a broken timestamp line is named and the good one still loads")

        // E a malformed size line refuses the file and leaves no entry
        let dE = decoder()
        var eOK = false
        if case .refused(.idx, let report) = dE.loadIdxReporting(header + "size: 720by480\n" + palette + ts("00:00:01:000", "000000010")) {
            eOK = report.entries == 0 && dE.entryCount == 0 && dE.frameSize() == nil
            if report.refused.count == 1, case .size = report.refused[0] { } else { eOK = false }
        }
        check(eOK, "E a malformed size line refuses the file and leaves no state")

        // F no size line at all refuses the file
        let dF = decoder()
        var fOK = false
        if case .refused(.idx, let report) = dF.loadIdxReporting(header + palette + ts("00:00:01:000", "000000010")) {
            fOK = report.entries == 0 && dF.entryCount == 0
        }
        check(fOK, "F a file with no size line is refused")

        // G only broken timestamp lines refuse the file
        let dG = decoder()
        var gOK = false
        if case .refused(.idx, let report) = dG.loadIdxReporting(header + size + palette + "timestamp: nonsense\n" + "timestamp: nonsense\n") {
            gOK = report.entries == 0 && report.refused.count == 2
        }
        check(gOK, "G a file of only broken timestamp lines is refused")

        // H an unparsable filepos refuses the ENTRY; a file with no usable entry left is refused for that
        // reason, not because the filepos was bad
        let dH = decoder()
        var hOK = false
        if case .refused(.idx, let report) = dH.loadIdxReporting(header + size + palette + ts("00:00:01:000", "ZZZZZZ")) {
            hOK = report.entries == 0 && dH.entryCount == 0
            if case .filepos(let line, _) = report.refused[0] { hOK = hOK && line == 4 }
        }
        check(hOK, "H a file whose only entry had a bad filepos is refused for having no usable entry")

        // H2 the file survives a bad filepos while a usable entry remains: the entry is dropped, the file loads
        let dH2 = decoder()
        var h2OK = false
        if case .loaded(let report) = dH2.loadIdxReporting(header + size + palette
                                                          + ts("00:00:01:000", "000000010")
                                                          + ts("00:00:02:000", "ZZZZZZ")
                                                          + ts("00:00:03:000", "000000030")) {
            h2OK = report.entries == 2 && dH2.entryCount == 2 && report.refused.count == 1
            if case .filepos(let line, _) = report.refused[0] { h2OK = h2OK && line == 5 }
        }
        check(h2OK, "H2 a bad filepos drops one entry and the file still loads")

        // H3 the bad entry is not silently replaced by offset 0: two entries survive, not three
        let dH3 = decoder()
        var h3OK = false
        if case .loaded(let report) = dH3.loadIdxReporting(header + size + palette
                                                          + ts("00:00:01:000", "000000010")
                                                          + ts("00:00:02:000", "ZZZZZZ")
                                                          + ts("00:00:03:000", "000000030")) {
            h3OK = report.entries == 2 && dH3.entryCount != 3
        }
        check(h3OK, "H3 an unparsable filepos never becomes entry zero")

        // I a truncated palette line is reported and does not by itself refuse the file
        let dI = decoder()
        var iOK = false
        if case .loaded(let report) = dI.loadIdxReporting(header + size + "palette: 000000, zz\n" + ts("00:00:01:000", "000000010")) {
            iOK = report.entries == 1
            if report.refused.count == 1, case .palette = report.refused[0] { } else { iOK = false }
        }
        check(iOK, "I a truncated palette line is reported and the file still loads")

        // J a clean file keeps exactly the entries it had, with nothing refused
        let dJ = decoder()
        let textJ = header + size + palette + ts("00:00:01:000", "000000010") + ts("00:00:02:000", "000000020")
        var jOK = false
        if case .loaded(let report) = dJ.loadIdxReporting(textJ) {
            jOK = report.entries == 2 && report.refused.isEmpty && dJ.entryCount == 2 && dJ.frameSize()?.w == 720
        }
        check(jOK, "J a clean file loads with nothing refused")

        // K the boolean-and-error wrapper answers nil on success and the error on refusal
        let dK = decoder()
        let dK2 = decoder()
        check(dK.loadIdx(textJ) == nil && dK2.loadIdx(header + "size: 0x0\n") == .idx,
              "K the wrapper answers nil on success and the error on refusal")

        // L the two halves of a timestamp line are two different refusals
        let dL = decoder()
        var lOK = false
        if case .refused(.idx, let report) = dL.loadIdxReporting(header + size + palette + "timestamp: nonsense\n" + ts("00:00:01:000", "ZZZZZZ")) {
            let kinds = report.refused.count == 2
            var first = false, second = false
            if case .timestamp = report.refused[0] { first = true }
            if case .filepos = report.refused[1] { second = true }
            lOK = kinds && first && second
        }
        check(lOK, "L a broken timestamp and a broken filepos are two different refusals")

        // M a refusal leaves no state: a good load after a refused one starts clean
        let dM = decoder()
        let _ = dM.loadIdxReporting(header + size + palette + ts("00:00:01:000", "ZZZZZZ"))
        var mOK = false
        if case .loaded(let report) = dM.loadIdxReporting(textJ) {
            mOK = report.entries == 2 && dM.entryCount == 2 && dM.frameSize()?.h == 480
        }
        check(mOK, "M a refused load leaves no state behind")

        // N the refusal share is a named constant, and half is still accepted
        let dN = decoder()
        var nOK = false
        if case .loaded(let report) = dN.loadIdxReporting(header + size + palette + ts("00:00:01:000", "000000010") + "timestamp: nonsense\n") {
            nOK = report.entries == 1 && LabVobSubDecoder.refusedTimestampShareLimit == 0.5
        }
        check(nOK, "N half the timestamp lines refused is still a load")

        // O more than half the timestamp lines refused refuses the file
        let dO = decoder()
        var oOK = false
        if case .refused(.idx, let report) = dO.loadIdxReporting(header + size + palette + ts("00:00:01:000", "000000010") + "timestamp: nonsense\n" + "timestamp: nonsense\n") {
            oOK = report.entries == 0
        }
        check(oOK, "O more than half refused refuses the file")

        // P the report counts what it kept even when the file is refused
        let dP = decoder()
        var pOK = false
        if case .refused(.idx, let report) = dP.loadIdxReporting(header + size + palette + ts("00:00:01:000", "000000010") + "timestamp: nonsense\n" + "timestamp: nonsense\n") {
            pOK = report.entries == 0 && report.refused.count == 2 && dP.frameSize() == nil
        }
        check(pOK, "P a refused load reports what it skipped and keeps no dimensions")

        // Q a size line inside the dimension bound still loads
        let dQ = decoder()
        var qOK = false
        if case .loaded = dQ.loadIdxReporting(header + "size: 4096x4096\n" + palette + ts("00:00:01:000", "000000010")) {
            qOK = dQ.frameSize()?.w == 4096
        }
        check(qOK, "Q a size at the dimension bound still loads")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { IdxRunner.main() } }
