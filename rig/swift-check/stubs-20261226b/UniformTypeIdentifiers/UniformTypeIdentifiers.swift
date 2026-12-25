// UniformTypeIdentifiers: UTType, the identifier type the export path and AVAssetWriter use.
//
// SOURCE OF EVERY SIGNATURE: UniformTypeIdentifiers' documented Swift API - UTType is a struct over a
// raw identifier string with static members for the types the system knows. Only the members a call
// site names are declared; more are added when a call site needs them.
// This proves signatures and types; no type is resolved against the system here.

@_exported import Foundation

public struct UTType: Hashable, RawRepresentable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init?(_ identifier: String) { self.rawValue = identifier }
    public init(filenameExtension: String) { self.rawValue = filenameExtension }
    public var identifier: String { rawValue }
    public var preferredFilenameExtension: String? { nil }

    public static let mpeg4Movie = UTType(rawValue: "public.mpeg-4")
    public static let quickTimeMovie = UTType(rawValue: "com.apple.quicktime-movie")
    public static let movie = UTType(rawValue: "public.movie")
    public static let video = UTType(rawValue: "public.video")
    public static let audio = UTType(rawValue: "public.audio")
    public static let image = UTType(rawValue: "public.image")
    public static let png = UTType(rawValue: "public.png")
    public static let jpeg = UTType(rawValue: "public.jpeg")
    public static let plainText = UTType(rawValue: "public.plain-text")
    public static let data = UTType(rawValue: "public.data")
    public static let item = UTType(rawValue: "public.item")
    public static let folder = UTType(rawValue: "public.folder")
    public static let fileURL = UTType(rawValue: "public.file-url")
}
