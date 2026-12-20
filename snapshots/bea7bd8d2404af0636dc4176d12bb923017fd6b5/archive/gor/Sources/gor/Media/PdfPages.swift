// PdfPages.swift - a PDF opens as a page-by-page picture playlist (owner 2026-12-07 12:45: "the player should open a pdf by drag and drop,
// and from the file browser too"). The player has no PDF decoder, so each page is drawn by PDFKit to a PNG in a per-file temp folder and the pages
// are loaded as mpv pictures: page 1 replaces, the rest are appended in order (next/previous file keys turn pages). Written, not compiled.
import AppKit
import Foundation
import PDFKit

enum PdfPages {
    /// Longest edge of a rendered page in pixels.
    static let longEdge: CGFloat = 2400
    /// Pages beyond this count are not rendered (a 2000-page scan would fill the disk); the first page log says so.
    static let maxPages = 400
    static var root: String { NSTemporaryDirectory() + "gor-pdf" }

    static func isPDF(_ path: String) -> Bool { path.lowercased().hasSuffix(".pdf") }
    /// True for a page picture this type rendered (the open path keeps the per-page picture timing for these).
    static func isPage(_ path: String) -> Bool { path.hasPrefix(root + "/") }

    /// The folder for one PDF: a name from the path and the modification time, so an edited file renders again and an unchanged one is reused.
    static func folder(for path: String) -> String {
        let mtime = ((try? FileManager.default.attributesOfItem(atPath: path))?[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
        var hash: UInt64 = 1469598103934665603
        for byte in (path + "|" + String(Int(mtime))).utf8 { hash = (hash ^ UInt64(byte)) &* 1099511628211 }
        return root + "/" + String(hash, radix: 16)
    }

    static func pageFile(_ folder: String, _ index: Int) -> String { folder + "/p" + String(format: "%04d", index + 1) + ".png" }

    /// Draws one page to a PNG file; false when the page or the file write fails.
    static func render(page: PDFPage, to file: String) -> Bool {
        let box = page.bounds(for: .mediaBox)
        guard box.width > 1, box.height > 1 else { return false }
        let scale = longEdge / max(box.width, box.height)
        let size = NSSize(width: (box.width * scale).rounded(), height: (box.height * scale).rounded())
        let image = page.thumbnail(of: size, for: .mediaBox)
        guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else { return false }
        return (try? png.write(to: URL(fileURLWithPath: file), options: .atomic)) != nil
    }

    /// Background render. `onPage(index, file)` runs on the MAIN queue for every page in order (index 0 first, as soon as it exists);
    /// `onDone(pageCount)` runs after the last one. A PDF that cannot be opened (or is locked) calls onFailure(reason) on the main queue.
    static func open(_ path: String, onPage: @escaping (Int, String) -> Void, onDone: @escaping (Int) -> Void, onFailure: @escaping (String) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            guard let doc = PDFDocument(url: URL(fileURLWithPath: path)) else {
                DispatchQueue.main.async { onFailure("not a readable pdf") }; return
            }
            if doc.isLocked { DispatchQueue.main.async { onFailure("the pdf is password protected") }; return }
            let folder = folder(for: path)
            try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
            let total = min(doc.pageCount, maxPages)
            guard total > 0 else { DispatchQueue.main.async { onFailure("the pdf has no pages") }; return }
            var delivered = 0
            for index in 0..<total {
                let file = pageFile(folder, index)
                if !FileManager.default.fileExists(atPath: file) {
                    guard let page = doc.page(at: index), render(page: page, to: file) else { continue }
                }
                delivered += 1
                DispatchQueue.main.async { onPage(index, file) }
            }
            DispatchQueue.main.async {
                if doc.pageCount > total { print("[pdf] \(doc.pageCount) pages, only the first \(total) rendered") }
                if delivered == 0 { onFailure("no page could be drawn") } else { onDone(delivered) }
            }
        }
    }
}
