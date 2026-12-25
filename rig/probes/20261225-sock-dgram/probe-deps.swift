import Foundation
struct MagnetProbe {}
enum MagnetTracker { static func hashBytes(_ s: String) -> [UInt8] { [] } }
indirect enum Bencode {
    case int(Int), bytes([UInt8]), list([Bencode]), dict([[UInt8]: Bencode])
    static func parse(_ b: [UInt8], _ i: inout Int, depth: Int = 0) -> Bencode? { nil }
}
