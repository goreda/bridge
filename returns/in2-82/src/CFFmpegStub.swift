// in2-79 STUB (INVENTED, written from the public text of CFFmpeg/shim.h lines 423-640 and L3SampleConvert.swift; no FFmpeg headers on this box).
// The C shim control flow of gorav_l3_swr_open/close/convert/drain/reinits/delay is ported line for line. The resampler (SwrContext) is a MODEL, not libswresample:
//   steady delay MODEL_DELAY input samples; cumulative output = floor(max(0, cumIn - MODEL_DELAY) * out / in); swr_get_delay = cumIn - ceil(cumOut * in / out), floor 0.
// So every number about delay or sample totals here is about the model plus the Swift accounting, never about libswresample. NOT_RUN: real swresample.
import Foundation
public let MODEL_DELAY: Int64 = 32
public let GORAV_L3_MAX_OUT_SAMPLES: Int64 = 262144
public struct AVFrame { public var nb_samples: Int32; public var sample_rate: Int32; public var format: Int32; public var channels: Int32
    public init(n: Int32, rate: Int32, format: Int32 = 1, channels: Int32 = 2) { nb_samples = n; sample_rate = rate; self.format = format; self.channels = channels } }
public struct SwrModel { var cumIn: Int64 = 0; var cumOut: Int64 = 0; var inRate: Int64; var outRate: Int64
    func totalOut(_ cin: Int64) -> Int64 { max(0, cin - MODEL_DELAY) * outRate / inRate }
    mutating func convert(_ n: Int64, cap: Int64) -> Int64 { cumIn += n; let want = totalOut(cumIn) - cumOut; let give = min(want, cap); cumOut += give; return give }
    mutating func flush() -> Int64 { let total = cumIn * outRate / inRate; let g = max(0, total - cumOut); cumOut += g; return g }
    func delay(inputRate: Int64) -> Int64 { max(0, cumIn - (cumOut * inRate + outRate - 1) / outRate) } }
public struct GorAVL3Swr { public var ctx: SwrModel?; var in_fmt: Int32 = 0; var in_rate: Int32 = 0; var in_ch: Int32 = 0; var out_rate: Int32 = 0; var reinits: Int32 = 0 }
func rescaleUp(_ a: Int64, _ b: Int64, _ c: Int64) -> Int64 { (a * b + c - 1) / c }
public func gorav_l3_swr_open() -> UnsafeMutablePointer<GorAVL3Swr>? { let p = UnsafeMutablePointer<GorAVL3Swr>.allocate(capacity: 1); p.initialize(to: GorAVL3Swr()); return p }
public func gorav_l3_swr_close(_ s: inout UnsafeMutablePointer<GorAVL3Swr>?) { guard let p = s else { return }; p.deinitialize(count: 1); p.deallocate(); s = nil }
public func gorav_l3_av_freep(_ p: inout UnsafeMutablePointer<UInt8>?) { p?.deallocate(); p = nil }
public func gorav_l3_swr_reinits(_ s: UnsafeMutablePointer<GorAVL3Swr>?) -> Int32 { s?.pointee.reinits ?? 0 }
public func gorav_l3_swr_delay(_ s: UnsafeMutablePointer<GorAVL3Swr>?, _ inputRate: Int64) -> Int64 { guard let s, let c = s.pointee.ctx else { return -1 }; return c.delay(inputRate: inputRate) }
let EINVAL: Int32 = -22, ENOSPC: Int32 = -28
public func gorav_l3_swr_convert(_ s: UnsafeMutablePointer<GorAVL3Swr>?, _ src: UnsafeMutablePointer<AVFrame>?, _ outRate: Int32,
                                 _ outData: inout UnsafeMutablePointer<UInt8>?, _ outSamples: inout Int32) -> Int32 {
    guard let s, let src else { return EINVAL }
    outData = nil; outSamples = 0
    if src.pointee.nb_samples <= 0 { return 0 }
    if src.pointee.sample_rate <= 0 || src.pointee.channels <= 0 || outRate <= 0 { return EINVAL }
    var tailSamples: Int64 = 0
    if s.pointee.ctx == nil || s.pointee.in_fmt != src.pointee.format || s.pointee.in_rate != src.pointee.sample_rate || s.pointee.out_rate != outRate || s.pointee.in_ch != src.pointee.channels {
        if var old = s.pointee.ctx {
            let oldDelay = old.delay(inputRate: Int64(s.pointee.in_rate))
            if oldDelay > 0 {
                let t64 = rescaleUp(oldDelay, Int64(s.pointee.out_rate), Int64(s.pointee.in_rate))
                if t64 > 0 && t64 <= GORAV_L3_MAX_OUT_SAMPLES { let t = old.flush(); if t > 0 { tailSamples = t } }
            }
            s.pointee.reinits += 1; s.pointee.ctx = nil
        }
        s.pointee.ctx = SwrModel(inRate: Int64(src.pointee.sample_rate), outRate: Int64(outRate))
        s.pointee.in_fmt = src.pointee.format; s.pointee.in_rate = src.pointee.sample_rate; s.pointee.out_rate = outRate; s.pointee.in_ch = src.pointee.channels
    }
    let need64 = rescaleUp(s.pointee.ctx!.delay(inputRate: Int64(src.pointee.sample_rate)) + Int64(src.pointee.nb_samples), Int64(outRate), Int64(src.pointee.sample_rate))
    if need64 < 0 { return EINVAL }
    if need64 + tailSamples > GORAV_L3_MAX_OUT_SAMPLES { return ENOSPC }
    let outCount = need64
    if outCount == 0 && tailSamples == 0 { return 0 }
    let buf = UnsafeMutablePointer<UInt8>.allocate(capacity: Int(outCount + tailSamples) * 4); buf.initialize(repeating: 0, count: Int(outCount + tailSamples) * 4); outData = buf
    let got = outCount > 0 ? s.pointee.ctx!.convert(Int64(src.pointee.nb_samples), cap: outCount) : 0
    outSamples = Int32(tailSamples + got)
    if outSamples == 0 { gorav_l3_av_freep(&outData) }
    return 0
}
public func gorav_l3_swr_drain(_ s: UnsafeMutablePointer<GorAVL3Swr>?, _ outData: inout UnsafeMutablePointer<UInt8>?, _ outSamples: inout Int32) -> Int32 {
    guard let s else { return EINVAL }
    outData = nil; outSamples = 0
    guard s.pointee.ctx != nil, s.pointee.out_rate > 0 else { return 0 }
    let need64 = rescaleUp(s.pointee.ctx!.delay(inputRate: Int64(s.pointee.in_rate)), Int64(s.pointee.out_rate), Int64(s.pointee.in_rate))
    if need64 > GORAV_L3_MAX_OUT_SAMPLES { return ENOSPC }
    if need64 == 0 { return 0 }
    let buf = UnsafeMutablePointer<UInt8>.allocate(capacity: Int(need64) * 4); outData = buf
    let r = s.pointee.ctx!.flush(); outSamples = Int32(r)
    if r == 0 { gorav_l3_av_freep(&outData) }
    return 0
}
