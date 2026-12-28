// StreamPayloadMeasure.swift
// One demux pass, per-stream payload bytes and packet counts, plus the per-stream facts a copy
// plan needs. The export preflight used to get these by running ffprobe and summing its packet
// JSON. There is no binary to run on the owner's machine, and libavformat offers no cheaper honest
// source for "bytes of this stream": the sample tables in a MOV/MP4 carry exact per-track sizes,
// but reading them means a second container parser beside FFmpeg's and covers one container family
// out of the several this path admits. So the pass reads every packet, and the budget bounds it.
import Foundation
import CFFmpeg
import GorAVCore

/// One stream's measured facts. `payloadBytes` is the sum of its packets' sizes as demuxed; it is a
/// measurement, never an estimate, and it is what the plan totals and the plan-versus-encoder check
/// compare.
public struct StreamPayload: Equatable, Sendable {
    public enum Kind: String, Equatable, Sendable { case video, audio, subtitle, data, other }

    public let index: Int
    public let kind: Kind
    /// nil when the container names no codec for the stream; never a placeholder string.
    public let codec: String?
    public let payloadBytes: Int64
    public let packets: Int
    /// Video streams only: the transfer characteristic as av_color_transfer_name spells it, nil
    /// when the container carries none (AVCOL_TRC_UNSPECIFIED) or the stream is not video.
    public let colorTransfer: String?
    public let isAttachedPicture: Bool

    public init(index: Int, kind: Kind, codec: String?, payloadBytes: Int64, packets: Int,
                colorTransfer: String?, isAttachedPicture: Bool) {
        self.index = index
        self.kind = kind
        self.codec = codec
        self.payloadBytes = payloadBytes
        self.packets = packets
        self.colorTransfer = colorTransfer
        self.isAttachedPicture = isAttachedPicture
    }
}

/// The shim hands the colour transfer over as the raw integer the C field carries
/// (`gorav_r10_stream_color_trc` returns `int`), while `av_color_transfer_name` and the `AVCOL_TRC_*`
/// constants are FFmpeg's C enum. This is the only place the two are reconciled: the comparison and the
/// name lookup both work in the enum's own type, and no call site casts to silence a mismatch.
private func avColorTransferCharacteristic(_ raw: Int32) -> AVColorTransferCharacteristic? {
    guard raw >= 0 else { return nil }
    return AVColorTransferCharacteristic(rawValue: UInt32(bitPattern: raw))
}

/// The four ways a measure produces no inventory. The names are the caller's, so its own refusal
/// type maps case for case and no UI branch changes.
public enum PayloadMeasureRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case sourceUnreadable
    case deadlineExceeded
    case cancelled
    case failed(String)

    public var description: String {
        switch self {
        case .sourceUnreadable: return "source unreadable"
        case .deadlineExceeded: return "deadline exceeded"
        case .cancelled: return "cancelled"
        case .failed(let reason): return reason
        }
    }
}

public enum StreamPayloadMeasure {
    /// Read every packet of a local file and total them per stream.
    ///
    /// - path: absolute local path. The export path measures the file the user picked, so a remote
    ///   or relative path is refused by name rather than opened.
    /// - pinnedRoots: the inventory's own path pin, as MediaInventory.load applies it. The export
    ///   caller passes the file's own directory.
    /// - budgetSeconds: the pass is O(file). Checked between packets, so it lands within one
    ///   packet of the budget rather than at a fixed step count.
    /// - isCancelled: polled between packets. A cancelled measure returns .cancelled and no
    ///   partial inventory, because a partial total would read as a measurement.
    public static func measure(path: String,
                               pinnedRoots: [URL],
                               budgetSeconds: Double,
                               isCancelled: () -> Bool = { false }) throws -> [StreamPayload] {
        guard path.hasPrefix("/"), !path.contains("://") else {
            throw PayloadMeasureRefusal.failed("export inventory reads absolute local paths only")
        }
        let resolved = URL(fileURLWithPath: path).resolvingSymlinksInPath().standardizedFileURL
        guard pinnedRoots.contains(where: { resolved.path == $0.path || resolved.path.hasPrefix($0.path + "/") }) else {
            throw PayloadMeasureRefusal.failed("outside pinned roots")
        }
        var f: UnsafeMutablePointer<AVFormatContext>?
        let rc = avformat_open_input(&f, resolved.path, nil, nil)
        guard rc >= 0, let fc = f else { throw PayloadMeasureRefusal.sourceUnreadable }
        defer { avformat_close_input(&f) }
        guard avformat_find_stream_info(fc, nil) >= 0 else { throw PayloadMeasureRefusal.sourceUnreadable }

        func name(_ p: UnsafePointer<CChar>?) -> String? { p.map { String(cString: $0) } }
        var streams: [StreamPayload] = []
        var bytes = [Int64](repeating: 0, count: Int(gorav_r10_stream_count(fc)))
        var packets = [Int](repeating: 0, count: bytes.count)
        for i32 in 0..<Int32(bytes.count) {
            let kind: StreamPayload.Kind = switch gorav_r10_stream_kind(fc, i32) {
            case 0: .video
            case 1: .audio
            case 3: .subtitle
            case 2: .data
            default: .other
            }
            let disposition = gorav_r10_stream_disposition(fc, i32)
            let attached = (disposition & gorav_r10_disposition_attached_pic()) != 0
            var transfer: String? = nil
            if kind == .video && !attached {
                if let trc = avColorTransferCharacteristic(gorav_r10_stream_color_trc(fc, i32)),
                   trc != AVCOL_TRC_UNSPECIFIED {
                    transfer = av_color_transfer_name(trc).map { String(cString: $0) }
                }
            }
            streams.append(StreamPayload(index: Int(i32), kind: kind,
                                         codec: name(gorav_r10_stream_codec_name(fc, i32)),
                                         payloadBytes: 0, packets: 0,
                                         colorTransfer: transfer, isAttachedPicture: attached))
        }

        let deadline = Date().addingTimeInterval(max(0, budgetSeconds))
        guard let pkt = av_packet_alloc() else { throw PayloadMeasureRefusal.failed("packet allocation failed") }
        defer { var p: UnsafeMutablePointer<AVPacket>? = pkt; av_packet_free(&p) }
        while true {
            if isCancelled() { throw PayloadMeasureRefusal.cancelled }
            if Date() >= deadline { throw PayloadMeasureRefusal.deadlineExceeded }
            let readRC = av_read_frame(fc, pkt)
            if readRC == gorav_av_err_eof() { break }
            guard readRC >= 0 else { throw PayloadMeasureRefusal.failed("av_read_frame failed (\(readRC))") }
            let index = Int(pkt.pointee.stream_index)
            if index >= 0 && index < bytes.count {
                bytes[index] += Int64(pkt.pointee.size)
                packets[index] += 1
            }
            av_packet_unref(pkt)
        }
        return streams.map { s in
            StreamPayload(index: s.index, kind: s.kind, codec: s.codec,
                          payloadBytes: bytes[s.index], packets: packets[s.index],
                          colorTransfer: s.colorTransfer, isAttachedPicture: s.isAttachedPicture)
        }
    }
}
