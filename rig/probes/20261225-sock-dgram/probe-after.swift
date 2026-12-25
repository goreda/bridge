import Foundation
import Darwin
private enum MagnetDHT {
    static let routers = [("router.bittorrent.com","6881"),("dht.transmissionbt.com","6881"),("router.utorrent.com","6881")]
    private struct Node: Hashable { let ip: UInt32; let port: UInt16 }
    static func lookup(hash: String, budgetMS: Int = 4000, shouldStop: (() -> Bool)? = nil) -> MagnetProbe? {
        let target = MagnetTracker.hashBytes(hash)
        guard shouldStop?() != true, target.count == 20 else { return nil }
        let fd = socket(AF_INET, Int32(SOCK_DGRAM.rawValue), 0); guard fd >= 0 else { return nil }
        defer { close(fd) }
        let ownID = (0..<20).map { _ in UInt8.random(in:0...255) }
        let query: [UInt8] = Array("d1:ad2:id20:".utf8) + ownID + Array("9:info_hash20:".utf8) + target
            + Array("e1:q9:get_peers1:t2:aa1:y1:qe".utf8)
        var ids: [Node: [UInt8]] = [:], asked = Set<Node>(), responders = Set<Node>(), values = Set<[UInt8]>()
        for (host, port) in routers {
            if shouldStop?() == true { return nil }
            var hints = addrinfo(); hints.ai_family = AF_INET; hints.ai_socktype = SOCK_DGRAM
            var info: UnsafeMutablePointer<addrinfo>?
            guard getaddrinfo(host, port, &hints, &info) == 0, let found = info else { continue }
            defer { freeaddrinfo(info) }
            guard shouldStop?() != true else { return nil }
            found.pointee.ai_addr.withMemoryRebound(to:sockaddr_in.self, capacity:1) {
                ids[Node(ip:$0.pointee.sin_addr.s_addr, port:UInt16(bigEndian:$0.pointee.sin_port))] = [UInt8](repeating:0xff,count:20)
            }
        }
        func distance(_ id: [UInt8]) -> [UInt8] { zip(id, target).map { $0 ^ $1 } }
        let deadline = Date().addingTimeInterval(Double(budgetMS)/1000)
        while Date() < deadline && shouldStop?() != true {
            let next = ids.keys.filter { !asked.contains($0) }
                .sorted { distance(ids[$0]!).lexicographicallyPrecedes(distance(ids[$1]!)) }.prefix(8)
            for node in next {
                asked.insert(node)
                var sin = sockaddr_in(); sin.sin_family = sa_family_t(AF_INET)
                sin.sin_port = node.port.bigEndian; sin.sin_addr.s_addr = node.ip
                _ = withUnsafePointer(to:&sin) { $0.withMemoryRebound(to:sockaddr.self, capacity:1) {
                    sendto(fd, query, query.count, 0, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
            }
            var waiter = pollfd(fd:fd, events:Int16(POLLIN), revents:0)
            while Date() < deadline && shouldStop?() != true {
                let remainingMS = Int32(max(1, min(300, deadline.timeIntervalSinceNow * 1000)))
                guard poll(&waiter, 1, remainingMS) > 0, Date() < deadline else { break }
                var buffer = [UInt8](repeating:0, count:4096)
                var from = sockaddr_in(); var length = socklen_t(MemoryLayout<sockaddr_in>.size)
                let got = withUnsafeMutablePointer(to:&from) { $0.withMemoryRebound(to:sockaddr.self, capacity:1) {
                    recvfrom(fd, &buffer, buffer.count, 0, $0, &length) } }
                guard got > 0 else { break }
                var at = 0
                guard case .dict(let top)? = Bencode.parse(Array(buffer.prefix(got)), &at),
                      case .dict(let reply)? = top[Array("r".utf8)] else { continue }
                responders.insert(Node(ip:from.sin_addr.s_addr, port:UInt16(bigEndian:from.sin_port)))
                if case .list(let list)? = reply[Array("values".utf8)] {
                    for case .bytes(let peer) in list where peer.count == 6 { values.insert(peer) }
                }
                if case .bytes(let nodes)? = reply[Array("nodes".utf8)] {
                    var k = 0
                    while k + 26 <= nodes.count {
                        var raw: UInt32 = 0
                        withUnsafeMutableBytes(of:&raw) { $0.copyBytes(from:nodes[(k+20)..<(k+24)]) }
                        let port = UInt16(nodes[k+24]) << 8 | UInt16(nodes[k+25])
                        let node = Node(ip:raw, port:port)
                        if port != 0, ids[node] == nil { ids[node] = Array(nodes[k..<(k+20)]) }
                        k += 26
                    }
                }
            }
            if !values.isEmpty && responders.count >= 3 { break }
        }
        if !values.isEmpty { return MagnetProbe(layer:.dht, seeders:nil, peers:values.count) }
        return responders.count >= 3 ? MagnetProbe(layer:.dht, seeders:0, peers:0) : nil
    }
}
