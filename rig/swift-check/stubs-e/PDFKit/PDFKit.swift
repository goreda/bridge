// Established by: the app target's call sites for this surface (not named here: this file is public).
// uses it. macOS ships PDFKit; Linux has no such module, so without this stub the whole gor app
// target stops at "no such module" and every file in it goes unmeasured.
//
// Every declaration below is Apple's documented PDFKit signature, and only members the tree's call
// sites use are declared. A member that is not here stays a counted gap in the file that needs it.
// This proves signatures and types; it says nothing about what PDFKit does at run time.
@_exported import AppKit

// Established by: Apple's PDFKit documentation, PDFDisplayBox (NS_ENUM) with mediaBox, cropBox,
// bleedBox, trimBox, artBox.
public enum PDFDisplayBox: Int {
    case mediaBox = 0
    case cropBox = 1
    case bleedBox = 2
    case trimBox = 3
    case artBox = 4
}

// Established by: Apple's PDFKit documentation, PDFDocument.init?(url: URL),
// PDFDocument.pageCount: Int { get }, PDFDocument.page(at index: Int) -> PDFPage?.
open class PDFDocument {
    public init?(url: URL) { return nil }
    open var pageCount: Int { 0 }
    open func page(at index: Int) -> PDFPage? { nil }
}

// Established by: Apple's PDFKit documentation, PDFPage.bounds(for box: PDFDisplayBox) -> NSRect
// and PDFPage.thumbnail(of size: NSSize, for box: PDFDisplayBox) -> NSImage.
open class PDFPage {
    open func bounds(for box: PDFDisplayBox) -> NSRect { .zero }
    open func thumbnail(of size: NSSize, for box: PDFDisplayBox) -> NSImage { NSImage(size: size) }
}
