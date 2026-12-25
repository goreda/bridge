// Compression: the two C entry points Depth.swift calls for its LZFSE-compressed depth payloads.
//
// SOURCE OF EVERY SIGNATURE: Apple's compression.h, which declares
//   size_t compression_encode_buffer(uint8_t *dst_buffer, size_t dst_size,
//                                    const uint8_t *src_buffer, size_t src_size,
//                                    void *scratch_buffer, compression_algorithm algorithm);
//   size_t compression_decode_buffer(uint8_t *dst_buffer, size_t dst_size,
//                                    const uint8_t *src_buffer, size_t src_size,
//                                    void *scratch_buffer, compression_algorithm algorithm);
// and the compression_algorithm enum. The tree's call sites are the check.
// This proves signatures and types; nothing is compressed here.

@_exported import Foundation

// Established by: compression.h - compression_algorithm (uint32 values, the four-character algorithm ids).
public enum compression_algorithm: UInt32 {
    case lz4 = 0x100
    case zlib = 0x205
    case lzma = 0x306
    case lzfse = 0x801
    case lz4_raw = 0x101
}

// The plain C spellings the tree uses (COMPRESSION_LZFSE and friends are macros over the enum).
public let COMPRESSION_LZ4: compression_algorithm = .lz4
public let COMPRESSION_ZLIB: compression_algorithm = .zlib
public let COMPRESSION_LZMA: compression_algorithm = .lzma
public let COMPRESSION_LZFSE: compression_algorithm = .lzfse
public let COMPRESSION_LZ4_RAW: compression_algorithm = .lz4_raw

public func compression_encode_buffer(_ dstBuffer: UnsafeMutablePointer<UInt8>, _ dstSize: Int,
                                      _ srcBuffer: UnsafePointer<UInt8>, _ srcSize: Int,
                                      _ scratchBuffer: UnsafeMutableRawPointer?,
                                      _ algorithm: compression_algorithm) -> Int { 0 }

public func compression_decode_buffer(_ dstBuffer: UnsafeMutablePointer<UInt8>, _ dstSize: Int,
                                      _ srcBuffer: UnsafePointer<UInt8>, _ srcSize: Int,
                                      _ scratchBuffer: UnsafeMutableRawPointer?,
                                      _ algorithm: compression_algorithm) -> Int { 0 }
