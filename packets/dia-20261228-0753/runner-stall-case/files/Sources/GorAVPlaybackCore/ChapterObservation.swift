import Foundation
import GorAVStateModels

/// CHAPTER OBSERVATION. mpv publishes chapter as the zero-based index of the chapter the
/// playhead is in, and answers no when the file has none. gorav navigates chapters end to end
/// (GorAVEmbeddedSession.navigateChapter commits a typed target) but published no chapter at
/// all, so a host could move the film to a chapter and could not observe which one it is in.
///
/// Scope, stated: only chapter is published here. mpv's chapter-list is a node list, and
/// ObservationValue has no node value, so a list would have to be flattened into a string map;
/// that is a separate decision and is not smuggled in under this one.
public func chapterObservation(index: Int?) -> (property: ObservationProperty, value: ObservationValue) {
    guard let index, index >= 0 else { return (.chapter, .none) }
    return (.chapter, .int(Int64(index)))
}

/// Publishes the current chapter and answers whether the store changed. One call site, so the
/// session cannot publish a chapter it did not commit to.
@discardableResult
public func publishChapterObservation(index: Int?, to store: ObservationStore) -> Bool {
    let observed = chapterObservation(index: index)
    return store.publish(observed.property, observed.value)
}

/// The chapter a landed position sits in, from the inventory's own spans.
///
/// Chapters run from their start until the next chapter's start, and the last one runs to the end
/// of the film. A position before the first start is in no chapter (nil); an empty inventory and a
/// non-finite position are nil too. Container order is preserved and never sorted: the entries
/// reaching here come from an inventory `ChapterNavigation.target` already accepted, so their
/// starts are nondecreasing, and a mapper that sorted would quietly accept a table the seek side
/// refuses.
///
/// This answers from a POSITION, not from the decoder's own chapter property - the engine exposes
/// no chapter property read today - so the position a caller passes is the session tracker's
/// estimate of where playback landed. That makes it a real readback rather than the target the seek
/// intended, and still an estimate: a caller that needs decoder truth has to wait for a property
/// read that does not exist yet.
public func chapterIndex(atSeconds position: Double, in entries: [ChapterNavigationEntry]) -> Int? {
    guard position.isFinite, !entries.isEmpty else { return nil }
    var current: Int? = nil
    for entry in entries {
        if position >= entry.startSeconds { current = entry.index } else { break }
    }
    return current
}

/// What a committed chapter seek may publish about where playback landed.
///
/// Two states reach this decision and only one of them is a publish. A tracker with no anchor
/// bound yet answers nil - that is "not known", not "no chapter" - and a landed position outside
/// every span the inventory supplied names no chapter. Both publish nothing: the previous
/// observation stands, because clearing it would record an absence nothing measured.
public enum ChapterPublishDecision: Equatable, Sendable {
    case publish(index: Int)
    case publishNothing(reason: ChapterPublishNothing)
}

public enum ChapterPublishNothing: Equatable, Sendable {
    /// No landed position came back: the tracker has no anchor bound yet, so there is nothing to
    /// read and nothing to claim.
    case noLandingReadback
    /// A landed position exists but sits outside every chapter span the inventory supplied.
    case outsideChapterSpans
}

/// The decision a session publishes from, taken over the readback's own optional so a caller
/// cannot hand a nil to the mapper and turn "not known" into "no chapter".
public func chapterPublishDecision(landedSeconds: Double?,
                                   in entries: [ChapterNavigationEntry]) -> ChapterPublishDecision {
    guard let landedSeconds, landedSeconds.isFinite else { return .publishNothing(reason: .noLandingReadback) }
    guard let index = chapterIndex(atSeconds: landedSeconds, in: entries) else {
        return .publishNothing(reason: .outsideChapterSpans)
    }
    return .publish(index: index)
}
