import Foundation

/// What the presenter needs to know about the source it is framing, carried to it as a value.
///
/// `MetalPresenter.swift:513` and `:1482` build the geometry from `f.width`/`f.height` - the frame's own
/// size - and the pixel aspect lives in the FFmpeg adapter's inventory (`MediaInventory.swift:232`,
/// `pixelAspect: Double?`), which the presenter never sees. So an anamorphic source is framed and
/// reported at its coded width.
///
/// This type carries the facts the presenter needs and nothing else. It changes **no** geometry by
/// itself: `presenterFrameSize` returns exactly what the presenter passes today, and
/// `presenterDisplaySize` returns what a future flip would pass instead. The flip is one call.
public struct PresenterSourceFacts: Equatable, Sendable {
    public let codedWidth: Int
    public let codedHeight: Int
    /// The inventory's nullable pixel aspect. Absent is absent - it is not 1.
    public let pixelAspect: Double?
    /// Where the aspect came from, carried so a reader can tell a selected-stream fact from an
    /// opened-decoder one without asking the inventory again.
    public let pixelAspectOrigin: String?

    public init(codedWidth: Int, codedHeight: Int, pixelAspect: Double?, pixelAspectOrigin: String?) {
        self.codedWidth = codedWidth
        self.codedHeight = codedHeight
        self.pixelAspect = pixelAspect
        self.pixelAspectOrigin = pixelAspectOrigin
    }
}

/// The size the presenter passes today, and must keep passing until the flip is decided: the coded size.
/// Written as a function rather than left implicit so the flip has one place to happen.
public func presenterFrameSize(_ facts: PresenterSourceFacts) -> (width: Int, height: Int) {
    (width: facts.codedWidth, height: facts.codedHeight)
}

/// The size a flipped presenter would pass: the display size, or the reason there is none.
/// A `nil` aspect is a refusal here, never the coded size - which is the whole point of carrying it.
public func presenterDisplaySize(_ facts: PresenterSourceFacts) -> Result<DisplaySize, DisplaySizeRefusal> {
    displaySize(codedWidth: facts.codedWidth, codedHeight: facts.codedHeight, pixelAspect: facts.pixelAspect)
}

/// Is the flip a real change for this source? True when the display size differs from the coded size -
/// which is exactly the set of sources whose framing would change if the presenter flipped.
public func presenterFlipWouldChangeFraming(_ facts: PresenterSourceFacts) -> Bool {
    guard case .success(let size) = presenterDisplaySize(facts) else { return false }
    let today = presenterFrameSize(facts)
    return size.width != today.width || size.height != today.height
}
