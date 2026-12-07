// EyeRectResolver.swift (in2-27, D2). Pure, Foundation only. vr180-look publishes a
// per-eye picture rect in the film-frame message as lines 'eye=L x y w h' and 'eye=R x y w h'.
// WireGeometry.rects must draw the PUBLISHED rects exactly: no drift calculation, no
// rounding, no offset; the output rects are the parsed Doubles unchanged (tested for ==).
// Parsing: tokens split on spaces and tabs; exactly 'eye=L' or 'eye=R' (upper case) plus four
//   numbers x y w h. Rejected with a reason: other eye names, wrong token count, a number that
//   does not parse, a non-finite number, a width or height <= 0 (negative or zero). x and y may
//   be negative. A rejected line is ignored: it never replaces an earlier good line.
// Duplicates: the LAST good line for an eye wins.
// Resolve: both eyes published -> [L, R] in that order and
//   '[wire] eyes L=<rect> R=<rect> src=shader'. Anything less -> only the left eye and
//   '[wire] eye-rect missing'. The left eye then is the published L when present, else the whole
//   frame (0, 0, frameW, frameH) (PROPOSAL: the frame is the neutral rect, it is not a drift
//   calculation). A published R without a published L is not drawn (PROPOSAL: the pair is
//   all or nothing). An unusable frame size (non-finite, <= 0) with no published L gives no
//   rects and the missing line.
// <rect> prints as "%.1f,%.1f,%.1fx%.1f" (x,y,wxh), the same as WireRectsLine; this only
// formats the log, the rects stay exact.
import Foundation

struct EyeRectResolver {
    struct Rect: Equatable { let x: Double, y: Double, width: Double, height: Double }
    enum Eye: String, Equatable { case L, R }

    enum Parsed: Equatable {
        case rect(Eye, Rect)
        case rejected(String)
    }

    struct Output: Equatable {
        let rects: [Rect]
        let log: String
        let published: Bool                 // both eyes were published and used
        let rejectedLines: [String]         // reasons, in input order
        let left: Rect?
        let right: Rect?
    }

    static func parse(_ line: String) -> Parsed {
        let t = line.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
        guard t.count == 5 else { return .rejected("expected 'eye=L|R x y w h', got \(t.count) tokens") }
        guard t[0] == "eye=L" || t[0] == "eye=R" else { return .rejected("unknown eye token") }
        let eye: Eye = t[0] == "eye=L" ? .L : .R
        var v: [Double] = []
        for s in t[1...] {
            guard let d = Double(s) else { return .rejected("eye=\(eye.rawValue): not a number") }
            guard d.isFinite else { return .rejected("eye=\(eye.rawValue): non-finite number") }
            v.append(d)
        }
        guard v[2] > 0, v[3] > 0 else { return .rejected("eye=\(eye.rawValue): width or height not positive") }
        return .rect(eye, Rect(x: v[0], y: v[1], width: v[2], height: v[3]))
    }

    static func text(_ r: Rect) -> String { String(format: "%.1f,%.1f,%.1fx%.1f", r.x, r.y, r.width, r.height) }

    static func valid(_ r: Rect) -> Bool { [r.x, r.y, r.width, r.height].allSatisfy { $0.isFinite } && r.width > 0 && r.height > 0 }

    /// From message lines.
    static func resolve(lines: [String], frameWidth: Double, frameHeight: Double) -> Output {
        var l: Rect? = nil, r: Rect? = nil
        var rejected: [String] = []
        for line in lines {
            guard line.contains("eye=") else { continue }     // not an eye line: other message content, ignored without a reason
            switch parse(line) {
            case .rect(.L, let x): l = x
            case .rect(.R, let x): r = x
            case .rejected(let why): rejected.append(why)
            }
        }
        return resolve(left: l, right: r, frameWidth: frameWidth, frameHeight: frameHeight, rejected: rejected)
    }

    /// From already published rects (an invalid rect counts as absent, with a reason).
    static func resolve(left: Rect?, right: Rect?, frameWidth: Double, frameHeight: Double, rejected: [String] = []) -> Output {
        var why = rejected
        var l = left, r = right
        if let x = l, !valid(x) { why.append("eye=L: rect not usable"); l = nil }
        if let x = r, !valid(x) { why.append("eye=R: rect not usable"); r = nil }
        if let l = l, let r = r {
            return Output(rects: [l, r], log: "[wire] eyes L=\(text(l)) R=\(text(r)) src=shader", published: true, rejectedLines: why, left: l, right: r)
        }
        let frameOK = frameWidth.isFinite && frameHeight.isFinite && frameWidth > 0 && frameHeight > 0
        if let l = l { return Output(rects: [l], log: "[wire] eye-rect missing", published: false, rejectedLines: why, left: l, right: r) }
        if frameOK {
            return Output(rects: [Rect(x: 0, y: 0, width: frameWidth, height: frameHeight)], log: "[wire] eye-rect missing", published: false, rejectedLines: why, left: nil, right: r)
        }
        why.append("frame size not usable")
        return Output(rects: [], log: "[wire] eye-rect missing", published: false, rejectedLines: why, left: nil, right: r)
    }
}
