// CoreText: the font and line types the gor app's typography path uses (Style.swift, SubtitleView.swift,
// MenuActions.swift, Music.swift, Wireframe.swift).
//
// SOURCE OF EVERY SIGNATURE. Each function is Core Text's documented C entry point, with its declared
// parameter order and types. The tree's call sites are the check: a wrong label, order or type fails the
// call that uses it. Nothing here runs; the bodies are empty or return a zero value.
//
// This proves signatures and types, not Apple's text layout.

@_exported import Foundation
@_exported import CoreFoundation
@_exported import CoreGraphics
@_exported import ImageIO

// MARK: - Primitive aliases
// Established by: CoreText/CTFont.h - CGGlyph is an unsigned short glyph index and UniChar is a UTF-16 unit.
public typealias CGGlyph = UInt16
public typealias UniChar = UInt16

// MARK: - Opaque objects
// Established by: CTFont.h, CTFontDescriptor.h, CTLine.h, CTRun.h, CTTypesetter.h. These are Core
// Foundation objects on macOS; as classes here they keep the reference semantics the tree relies on
// (caches keyed by CTFont, CFEqual comparisons, `as!` bridging from Any).

open class CTFont: NSObject {
    public override init() { super.init() }
}

open class CTFontDescriptor: NSObject {
    public override init() { super.init() }
}

open class CTLine: NSObject {
    public override init() { super.init() }
}

open class CTRun: NSObject {
    public override init() { super.init() }
}

open class CTTypesetter: NSObject {
    public override init() { super.init() }
}

// MARK: - Font creation
// Established by: CTFont.h
//   CTFontRef CTFontCreateWithName(CFStringRef name, CGFloat size, const CGAffineTransform *matrix);
//   CTFontRef CTFontCreateWithFontDescriptor(CTFontDescriptorRef descriptor, CGFloat size, const CGAffineTransform *matrix);
//   CTFontRef CTFontCreateWithGraphicsFont(CGFontRef graphicsFont, CGFloat size, const CGAffineTransform *matrix, CTFontDescriptorRef attributes);
//   CTFontRef CTFontCreateCopyWithAttributes(CTFontRef font, CGFloat size, const CGAffineTransform *matrix, CTFontDescriptorRef attributes);
public func CTFontCreateWithName(_ name: CFString, _ size: CGFloat,
                                 _ matrix: UnsafePointer<CGAffineTransform>?) -> CTFont { CTFont() }
public func CTFontCreateWithFontDescriptor(_ descriptor: CTFontDescriptor, _ size: CGFloat,
                                           _ matrix: UnsafePointer<CGAffineTransform>?) -> CTFont { CTFont() }
public func CTFontCreateWithGraphicsFont(_ graphicsFont: CGFont, _ size: CGFloat,
                                         _ matrix: UnsafePointer<CGAffineTransform>?,
                                         _ attributes: CTFontDescriptor?) -> CTFont { CTFont() }
public func CTFontCreateCopyWithAttributes(_ font: CTFont, _ size: CGFloat,
                                           _ matrix: UnsafePointer<CGAffineTransform>?,
                                           _ attributes: CTFontDescriptor?) -> CTFont { CTFont() }

// MARK: - Font metrics
// Established by: CTFont.h - CGFloat CTFontGetCapHeight(CTFontRef), CTFontGetAscent, CTFontGetDescent.
public func CTFontGetCapHeight(_ font: CTFont) -> CGFloat { 0 }
public func CTFontGetAscent(_ font: CTFont) -> CGFloat { 0 }
public func CTFontGetDescent(_ font: CTFont) -> CGFloat { 0 }
public func CTFontGetLeading(_ font: CTFont) -> CGFloat { 0 }

// Established by: CTFont.h - CFStringRef CTFontCopyFamilyName(CTFontRef).
public func CTFontCopyFamilyName(_ font: CTFont) -> CFString { CFStringCreateWithCString(nil, "", 0x08000100)! }

// Established by: CTFont.h - CFDictionaryRef CTFontCopyVariation(CTFontRef) (axis tag -> value).
public func CTFontCopyVariation(_ font: CTFont) -> CFDictionary? { nil }

// Established by: CTFont.h - CFArrayRef CTFontCopyVariationAxes(CTFontRef), one dictionary per axis
// keyed by kCTFontVariationAxis*Key.
public func CTFontCopyVariationAxes(_ font: CTFont) -> CFArray? { nil }

// Established by: CTFont.h - CTFontSymbolicTraits CTFontGetSymbolicTraits(CTFontRef).
public func CTFontGetSymbolicTraits(_ font: CTFont) -> CTFontSymbolicTraits { [] }

// Established by: CTFont.h -
//   bool CTFontGetGlyphsForCharacters(CTFontRef font, const UniChar characters[], CGGlyph glyphs[], CFIndex count);
public func CTFontGetGlyphsForCharacters(_ font: CTFont, _ characters: UnsafePointer<UniChar>,
                                         _ glyphs: UnsafeMutablePointer<CGGlyph>, _ count: CFIndex) -> Bool { false }

// Established by: CTFont.h -
//   CGRect CTFontGetBoundingRectsForGlyphs(CTFontRef font, CTFontOrientation orientation,
//                                          const CGGlyph glyphs[], CGRect boundingRects[], CFIndex count);
public func CTFontGetBoundingRectsForGlyphs(_ font: CTFont, _ orientation: CTFontOrientation,
                                            _ glyphs: UnsafePointer<CGGlyph>,
                                            _ boundingRects: UnsafeMutablePointer<CGRect>?,
                                            _ count: CFIndex) -> CGRect { .zero }

// Established by: CTFont.h - CGPathRef CTFontCreatePathForGlyph(CTFontRef font, CGGlyph glyph, const CGAffineTransform *matrix).
public func CTFontCreatePathForGlyph(_ font: CTFont, _ glyph: CGGlyph,
                                     _ matrix: UnsafePointer<CGAffineTransform>?) -> CGPath? { nil }

// Established by: CTFont.h - CTFontOrientation is a uint32 enum: kCTFontOrientationDefault,
// kCTFontOrientationHorizontal, kCTFontOrientationVertical. The tree passes `.default`.
public enum CTFontOrientation: UInt32 {
    case `default` = 0
    case horizontal = 1
    case vertical = 2
}

// Established by: CTFontTraits.h - CTFontSymbolicTraits is an option set; kCTFontTraitColorGlyphs = (1 << 13).
public struct CTFontSymbolicTraits: OptionSet, Hashable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let traitItalic = CTFontSymbolicTraits(rawValue: 1 << 0)
    public static let traitBold = CTFontSymbolicTraits(rawValue: 1 << 1)
    public static let traitColorGlyphs = CTFontSymbolicTraits(rawValue: 1 << 13)
    public static let traitVertical = CTFontSymbolicTraits(rawValue: 1 << 14)
}

// MARK: - Font descriptors
// Established by: CTFontDescriptor.h -
//   CTFontDescriptorRef CTFontDescriptorCreateWithAttributes(CFDictionaryRef attributes);
//   CFTypeRef CTFontDescriptorCopyAttribute(CTFontDescriptorRef descriptor, CFStringRef attribute);
public func CTFontDescriptorCreateWithAttributes(_ attributes: CFDictionary) -> CTFontDescriptor { CTFontDescriptor() }
public func CTFontDescriptorCopyAttribute(_ descriptor: CTFontDescriptor,
                                          _ attribute: CFString) -> CFTypeRef? { nil }

// MARK: - Font manager
// Established by: CTFontManager.h -
//   bool CTFontManagerRegisterFontsForURL(CFURLRef fontURL, CTFontManagerScope scope, CFErrorRef *error);
//   bool CTFontManagerUnregisterFontsForURL(CFURLRef fontURL, CTFontManagerScope scope, CFErrorRef *error);
//   CFArrayRef CTFontManagerCreateFontDescriptorsFromURL(CFURLRef fileURL);
// CTFontManagerScope is a uint32 enum; the tree passes `.process`.
public enum CTFontManagerScope: UInt32 {
    case none = 0
    case process = 1
    case persistent = 2
    case session = 3
}
public func CTFontManagerRegisterFontsForURL(_ fontURL: CFURL, _ scope: CTFontManagerScope,
                                             _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Bool { false }
public func CTFontManagerUnregisterFontsForURL(_ fontURL: CFURL, _ scope: CTFontManagerScope,
                                               _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Bool { false }
public func CTFontManagerCreateFontDescriptorsFromURL(_ fileURL: CFURL) -> CFArray? { nil }

// MARK: - Lines and runs
// Established by: CTLine.h -
//   CTLineRef CTLineCreateWithAttributedString(CFAttributedStringRef attrString);
//   double CTLineGetTypographicBounds(CTLineRef line, CGFloat *ascent, CGFloat *descent, CGFloat *leading);
//   CGRect CTLineGetBoundsWithOptions(CTLineRef line, CTLineBoundsOptions options);
//   void CTLineDraw(CTLineRef line, CGContextRef context);
//   CFArrayRef CTLineGetGlyphRuns(CTLineRef line);
//   double CTLineGetPenOffsetForFlush(CTLineRef line, CGFloat flushFactor, double flushWidth);
public func CTLineCreateWithAttributedString(_ attrString: NSAttributedString) -> CTLine { CTLine() }
public func CTLineGetTypographicBounds(_ line: CTLine, _ ascent: UnsafeMutablePointer<CGFloat>?,
                                       _ descent: UnsafeMutablePointer<CGFloat>?,
                                       _ leading: UnsafeMutablePointer<CGFloat>?) -> Double { 0 }
public func CTLineGetBoundsWithOptions(_ line: CTLine, _ options: CTLineBoundsOptions) -> CGRect { .zero }
public func CTLineDraw(_ line: CTLine, _ context: CGContext) {}
public func CTLineGetGlyphRuns(_ line: CTLine) -> CFArray { fatalError("shim: not compiled on Linux") }
public func CTLineGetPenOffsetForFlush(_ line: CTLine, _ flushFactor: CGFloat, _ flushWidth: Double) -> Double { 0 }

// Established by: CTLine.h - CTLineBoundsOptions is an option set; kCTLineBoundsUseGlyphPathBounds = (1 << 0),
// kCTLineBoundsUseOpticalBounds = (1 << 1). The tree passes [.useGlyphPathBounds].
public struct CTLineBoundsOptions: OptionSet, Hashable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let excludeTypographicLeading = CTLineBoundsOptions(rawValue: 1 << 0)
    public static let useGlyphPathBounds = CTLineBoundsOptions(rawValue: 1 << 1)
    public static let useOpticalBounds = CTLineBoundsOptions(rawValue: 1 << 2)
}

// Established by: CTRun.h -
//   CFIndex CTRunGetGlyphCount(CTRunRef run);
//   void CTRunGetPositions(CTRunRef run, CFRange range, CGPoint *positions);
//   void CTRunGetGlyphs(CTRunRef run, CFRange range, CGGlyph *buffer);
//   double CTRunGetTypographicBounds(CTRunRef run, CFRange range, CGFloat *ascent, CGFloat *descent, CGFloat *leading);
//   CFDictionaryRef CTRunGetAttributes(CTRunRef run);
public func CTRunGetGlyphCount(_ run: CTRun) -> CFIndex { 0 }
public func CTRunGetPositions(_ run: CTRun, _ range: CFRange, _ positions: UnsafeMutablePointer<CGPoint>) {}
public func CTRunGetGlyphs(_ run: CTRun, _ range: CFRange, _ buffer: UnsafeMutablePointer<CGGlyph>) {}
public func CTRunGetTypographicBounds(_ run: CTRun, _ range: CFRange, _ ascent: UnsafeMutablePointer<CGFloat>?,
                                      _ descent: UnsafeMutablePointer<CGFloat>?,
                                      _ leading: UnsafeMutablePointer<CGFloat>?) -> Double { 0 }
public func CTRunGetAttributes(_ run: CTRun) -> CFDictionary { fatalError("shim: not compiled on Linux") }

// MARK: - Typesetter
// Established by: CTTypesetter.h -
//   CTTypesetterRef CTTypesetterCreateWithAttributedString(CFAttributedStringRef string);
//   CFIndex CTTypesetterSuggestLineBreak(CTTypesetterRef typesetter, CFIndex startIndex, double width);
//   CTLineRef CTTypesetterCreateLine(CTTypesetterRef typesetter, CFRange stringRange);
public func CTTypesetterCreateWithAttributedString(_ attrString: NSAttributedString) -> CTTypesetter { CTTypesetter() }
public func CTTypesetterSuggestLineBreak(_ typesetter: CTTypesetter, _ startIndex: CFIndex,
                                         _ width: Double) -> CFIndex { 0 }
public func CTTypesetterCreateLine(_ typesetter: CTTypesetter, _ range: CFRange) -> CTLine { CTLine() }

// MARK: - Attribute and variation-axis keys
// Established by: CTFont.h / CTFontDescriptor.h / CTStringAttributes.h. Each is a CFString constant;
// the tree passes them as CFString or casts them with `as String`.
public let kCTFontAttributeName: CFString = CFStringCreateWithCString(nil, "kCTFontAttributeName", 0x08000100)!
public let kCTFontNameAttribute: CFString = CFStringCreateWithCString(nil, "kCTFontNameAttribute", 0x08000100)!
public let kCTFontVariationAttribute: CFString = CFStringCreateWithCString(nil, "kCTFontVariationAttribute", 0x08000100)!
public let kCTForegroundColorFromContextAttributeName: CFString = CFStringCreateWithCString(nil, "kCTForegroundColorFromContextAttributeName", 0x08000100)!
public let kCTFontVariationAxisIdentifierKey: CFString = CFStringCreateWithCString(nil, "kCTFontVariationAxisIdentifierKey", 0x08000100)!
public let kCTFontVariationAxisNameKey: CFString = CFStringCreateWithCString(nil, "kCTFontVariationAxisNameKey", 0x08000100)!
public let kCTFontVariationAxisMinimumValueKey: CFString = CFStringCreateWithCString(nil, "kCTFontVariationAxisMinimumValueKey", 0x08000100)!
public let kCTFontVariationAxisMaximumValueKey: CFString = CFStringCreateWithCString(nil, "kCTFontVariationAxisMaximumValueKey", 0x08000100)!
public let kCTFontVariationAxisDefaultValueKey: CFString = CFStringCreateWithCString(nil, "kCTFontVariationAxisDefaultValueKey", 0x08000100)!
