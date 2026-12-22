// Established by: the app target's call sites for this surface (not named here: this file is public).
//
// macOS ships CommonCrypto in the SDK; Linux has no such module at all, so without this stub the
// whole target that imports it stops at "no such module" and every file above it goes unmeasured.
// Declarations are the ones Apple's CommonCrypto/CommonDigest.h documents and that the tree's call
// sites use. Nothing is declared to silence an error it does not describe: a symbol that is not
// here stays a counted gap in the file that needs it.
//
// This proves signatures and types. It says nothing about what the digest does at run time.
@_exported import Foundation

public typealias CC_LONG = UInt32

// Established by: Apple's CommonCrypto/CommonDigest.h, CC_SHA256_DIGEST_LENGTH (32 bytes).
public var CC_SHA256_DIGEST_LENGTH: Int32 { 32 }

// Established by: Apple's CommonCrypto/CommonDigest.h,
// `unsigned char *CC_SHA256(const void *data, CC_LONG len, unsigned char *md)`.
public func CC_SHA256(_ data: UnsafeRawPointer?, _ len: CC_LONG,
                      _ md: UnsafeMutablePointer<UInt8>?) -> UnsafeMutablePointer<UInt8>? { md }
