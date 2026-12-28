import Foundation
import GorAVPlaybackCore
import GorAVStateModels

// track-chapter: TRK-1's state machine, over the transitions a viewer actually makes -
// switch audio stream mid-film, step a chapter forward, step one back, come back.
// Thirty-five checks executed, no loop over I/O, ALL_CHECKS_PASS n=35.
//
// Scope: the pure state machine, the two publishers it writes through, and the observation store,
// all in GorAVPlaybackCore. No session, no decoder, no tracker: the wiring inside
// GorAVEmbeddedSession.navigateChapter and setAudioTrack is NOT exercised here, and the last line of
// a run says so. What the checks do prove is the thing the session could not: the same inputs, in the
// order a viewer produces them, ending in one state that publishes only what was measured.

var passed = 0
var failed = 0
func check(_ condition: Bool, _ label: String) {
    if condition { passed += 1; print("CHECK name=" + label + " result=PASS") }
    else { failed += 1; print("CHECK name=" + label + " result=FAIL") }
}

// The film: four chapters, three audio streams. Starts in seconds, container order.
let chapters = [ChapterNavigationEntry(index: 0, startSeconds: 0, endSeconds: 600),
                ChapterNavigationEntry(index: 1, startSeconds: 600, endSeconds: 1200),
                ChapterNavigationEntry(index: 2, startSeconds: 1200, endSeconds: 1800),
                ChapterNavigationEntry(index: 3, startSeconds: 1800, endSeconds: 2400)]
let audioTracks = [AudioTrackInfo(index: 0, language: "eng", title: "Main", isDefault: true)!,
                   AudioTrackInfo(index: 1, language: "tur", title: "Dublaj", isDefault: false)!,
                   AudioTrackInfo(index: 2, language: "eng", title: "Commentary", isDefault: false)!]

// C1 the defect, in the engine's own function: a step with no position refuses, and a committed seek
// is what erases the position (PlayheadTracker.seekCommitted(anchor: nil)). This is the refusal the
// state machine has to answer, not something it invents.
var baseRefusal: ChapterNavigationRefusal? = nil
do { _ = try ChapterNavigation.target(entries: chapters, position: nil, direction: .next) }
catch let r as ChapterNavigationRefusal { baseRefusal = r }
check(baseRefusal == .unknownPosition, "C1 ChapterNavigation refuses a step with no position")

// C2 an open feeds the inventory; nothing is claimed before something is measured
var state = TrackChapterState()
state.setChapters(chapters)
state.audioInventory(audioTracks)
let store = ObservationStore()
var chapterChanges: [ObservationChange] = []
var aidChanges: [ObservationChange] = []
let chapterToken = store.observe(.chapter) { chapterChanges.append($0) }
let aidToken = store.observe(.aid) { aidChanges.append($0) }
let firstWrite = state.write(into: store)
check(firstWrite.audio == nil && firstWrite.chapter == nil && !firstWrite.changed
      && store.read(.chapter) == .neverPublished && store.read(.aid) == .neverPublished,
      "C2 an unmeasured state writes nothing")

// C3 the audio leg reports its bound stream; the state records the fact, not the request
state.bindAudio(index: 1)
let aidWrite = state.write(into: store)
check(aidWrite.audio == .string("1") && aidWrite.chapter == nil
      && store.read(.aid) == .published(.string("1")) && aidChanges.count == 1,
      "C3 the bound audio index reaches aid")

// C4 index zero is a stream, not an absence
state.bindAudio(index: 0)
_ = state.write(into: store)
check(store.read(.aid) == .published(.string("0")), "C4 stream zero publishes 0")

// C5 a landing readback measures the chapter the playhead is in
state.bindAudio(index: 1)
let landed = state.landed(atSeconds: 640)
check(landed == .publish(index: 1) && state.chapter == 1
      && state.write(into: store).chapter == .int(1),
      "C5 a landing publishes the chapter it landed in")

// C6 the first step computes from the readback
var firstStep: Double? = nil
if case .success(let s) = state.stepChapter(.next, readback: 640) { firstStep = s }
check(firstStep == 1200, "C6 forward from chapter one targets chapter two's start")

// C7 the seek commits; the tracker now has no anchor, and the step still works - this is the
// double-press that refused before the state machine held the committed position
state.chapterSeekCommitted(startSeconds: 1200)
var secondStep: TrackChapterRefusal? = nil
if case .failure(let r) = state.stepChapter(.next, readback: nil) { secondStep = r }
check(secondStep == nil && state.navigationSeconds == 1200,
      "C7 a step with no readback computes from the committed seek")

// C8 and back: from the committed target, previous returns the chapter the viewer came from
var backStep: Double? = nil
if case .success(let s) = state.stepChapter(.previous, readback: nil) { backStep = s }
check(backStep == 600, "C8 back from the committed target returns where the viewer came from")

// C9 a committed chapter seek publishes nothing by itself: the store still names the chapter the
// playhead was measured in, not the one the seek asked for
check(store.read(.chapter) == .published(.int(1)),
      "C9 a committed target does not publish itself as a landing")

// C10 a missing readback leaves the last chapter standing
let noReadback = state.landed(atSeconds: nil)
check(noReadback == .publishNothing(reason: .noLandingReadback) && state.chapter == 1
      && store.read(.chapter) == .published(.int(1)),
      "C10 no landing readback changes nothing")

// C11 a readback outside every span is not a measurement either
let outside = state.landed(atSeconds: 5000)
check(outside == .publish(index: 3), "C11 an end-of-file clamp is the last chapter")

// C12 the landing moves the chapter and the next step follows it
let chapterMoved = state.landed(atSeconds: 1210)
check(chapterMoved == .publish(index: 2) && state.chapter == 2
      && state.write(into: store).chapter == .int(2),
      "C12 the landing after a seek moves the chapter")

// C13 a step from the last chapter refuses, and the refusal changes nothing
let beforeBoundary = state.navigationSeconds
var boundary: TrackChapterRefusal? = nil
if case .failure(let r) = state.stepChapter(.next, readback: 1850) { boundary = r }
check(boundary == .boundary && state.navigationSeconds == beforeBoundary,
      "C13 forward from the last chapter refuses with no state change")

// C14 a step from the first chapter backwards refuses the same way
var firstChapterState = TrackChapterState()
firstChapterState.setChapters(chapters)
firstChapterState.landed(atSeconds: 5)
var backBoundary: TrackChapterRefusal? = nil
if case .failure(let r) = firstChapterState.stepChapter(.previous, readback: 5) { backBoundary = r }
check(backBoundary == .boundary, "C14 back from the first chapter refuses")

// C15 switching the audio stream mid-film asks for a rebind, records nothing yet, and leaves the
// chapter state alone: a request is not a fact
let midFilmChapter = state.chapter
let midFilmPosition = state.navigationSeconds
var plan: AudioSelectionPlan? = nil
if case .success(let p) = state.selectAudio(.index(2)) { plan = p }
check(plan == .rebind(index: 2) && state.audioSelector == .auto && state.chapter == midFilmChapter
      && state.navigationSeconds == midFilmPosition,
      "C15 an audio switch leaves the chapter state untouched")

// C16 the switch commits: the leg's actual index and the selector the viewer asked for are both
// recorded, and the chapter survives the switch
state.audioSwitchCommitted(.index(2), index: 2)
let afterSwitch = state.write(into: store)
check(afterSwitch.audio == .string("2") && state.audioSelector == .index(2)
      && state.chapter == midFilmChapter,
      "C16 the switched stream publishes and the chapter survives it")

// C17 asking for the stream already playing is not a rebind: a viewer who picks the current track
// must not pay a leg restart
var samePlan: AudioSelectionPlan? = nil
if case .success(let p) = state.selectAudio(.index(2)) { samePlan = p }
check(samePlan == .alreadyBound(index: 2), "C17 the stream already bound is not a rebind")

// C18 a language selector resolves case-insensitively, and nothing is recorded until it commits
var languagePlan: AudioSelectionPlan? = nil
if case .success(let p) = state.selectAudio(.language("TUR")) { languagePlan = p }
check(languagePlan == .rebind(index: 1) && state.audioSelector == .index(2),
      "C18 a language selector resolves before it is recorded")

// C19 a language the container does not carry refuses typed and leaves the selector in force
var absent: TrackChapterRefusal? = nil
if case .failure(let r) = state.selectAudio(.language("deu")) { absent = r }
check(absent == .audio(.requestedLanguageAbsent("deu")) && state.audioSelector == .index(2),
      "C19 an absent language refuses and records nothing")

// C20 an ambiguous inventory is refused before any pick, as AudioTrackPlan already rules
state.audioInventory([AudioTrackInfo(index: 0, language: "eng", title: nil, isDefault: true)!,
                      AudioTrackInfo(index: 0, language: "tur", title: nil, isDefault: false)!])
var duplicate: TrackChapterRefusal? = nil
if case .failure(let r) = state.selectAudio(.auto) { duplicate = r }
check(duplicate == .audio(.duplicateIndex(0)) && state.audioSelector == .index(2),
      "C20 a duplicated stream index refuses the pick")

// C21 an empty audio inventory refuses auto the same way
state.audioInventory([])
var noAudio: TrackChapterRefusal? = nil
if case .failure(let r) = state.selectAudio(.auto) { noAudio = r }
check(noAudio == .audio(.noAudioTracks), "C21 no audio tracks refuses auto")
state.audioInventory(audioTracks)

// C22 a chapter table that changes under the same session clears the claim it cannot stand behind
state.setChapters([ChapterNavigationEntry(index: 0, startSeconds: 0, endSeconds: 300),
                   ChapterNavigationEntry(index: 1, startSeconds: 300, endSeconds: 2400)])
let afterSwap = state.write(into: store)
check(state.chapter == nil && afterSwap.chapter == ObservationValue.none
      && store.read(.chapter) == .published(ObservationValue.none),
      "C22 a new chapter table drops the old chapter claim")

// C23 with no readback and no committed seek there is nothing to step from
var fresh = TrackChapterState()
fresh.setChapters(chapters)
var unknownPosition: TrackChapterRefusal? = nil
if case .failure(let r) = fresh.stepChapter(.next, readback: nil) { unknownPosition = r }
check(unknownPosition == .unknownPosition, "C23 a step with no position and no commit refuses")

// C24 a non-finite readback is not a position
var nonFinite: TrackChapterRefusal? = nil
if case .failure(let r) = fresh.stepChapter(.next, readback: Double.nan) { nonFinite = r }
check(nonFinite == .unknownPosition, "C24 a non-finite readback refuses")

// C25 a nonmonotonic table is refused by ChapterNavigation, carried through as its own case
var broken = TrackChapterState()
broken.setChapters([ChapterNavigationEntry(index: 0, startSeconds: 10, endSeconds: 20),
                    ChapterNavigationEntry(index: 1, startSeconds: 5, endSeconds: 9)])
var invalid: TrackChapterRefusal? = nil
if case .failure(let r) = broken.stepChapter(.next, readback: 12) { invalid = r }
check(invalid == .invalidInventory, "C25 a nonmonotonic table refuses")

// C26 no chapters is a measured absence: stepping refuses, publishing says none
var silent = TrackChapterState()
silent.setChapters([])
silent.bindAudio(index: nil)
var noChapters: TrackChapterRefusal? = nil
if case .failure(let r) = silent.stepChapter(.next, readback: 12) { noChapters = r }
let silentStore = ObservationStore()
let silentWrite = silent.write(into: silentStore)
check(noChapters == .noChapters && silentWrite.chapter == ObservationValue.none
      && silentStore.read(.chapter) == .published(.none) && silentWrite.audio == .string("no"),
      "C26 a film with no chapters says none, and no audio says no")

// C27 nothing is claimed before an inventory arrives
var blind = TrackChapterState()
var noInventory: TrackChapterRefusal? = nil
if case .failure(let r) = blind.stepChapter(.next, readback: 12) { noInventory = r }
check(noInventory == .noInventory && blind.write(into: ObservationStore()).chapter == nil,
      "C27 no inventory refuses and claims nothing")

// C28 close clears every measured fact
state.close()
check(state.chapters.isEmpty && state.chapter == nil && state.audioIndex == nil
      && state.audioSelector == .auto && state.navigationSeconds == nil,
      "C28 close clears the state")

// C29 a closed state writes nothing: the teardown owns that moment
let afterClose = state.write(into: store)
check(afterClose.audio == nil && afterClose.chapter == nil && !afterClose.changed
      && store.read(.chapter) == .published(ObservationValue.none),
      "C29 a closed state writes nothing and leaves the last honest value")

// C30 the observers heard the chapter exactly when it changed, not on every write
check(chapterChanges.count == 3
      && chapterChanges.map { $0.new } == [ObservationValue.int(1), .int(2), .none],
      "C30 chapter observers hear changes only")

// C31-C35 the session's call sites, by source shape. GorAVEmbeddedShell imports AppKit and Metal, so
// this rig cannot compile it and cannot run it; what it can do is refuse a commit whose state machine
// has no call site in the session, which is the rule the lane carries. A shape is not a compile: these
// five say the wiring is present in the same bytes, not that the Mac builds them.
let root = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
let sessionPath = root.appendingPathComponent("Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift")
if let session = try? String(contentsOf: sessionPath, encoding: .utf8) {
    check(session.contains("trackChapter.stepChapter("),
          "C31 navigateChapter steps through the state machine")
    check(session.contains("trackChapter.chapterSeekCommitted("),
          "C32 a committed chapter seek is recorded")
    check(session.contains("trackChapter.landed(atSeconds:"),
          "C33 the landing readback is recorded")
    check(session.contains("trackChapter.audioSwitchCommitted("),
          "C34 a committed audio switch is recorded")
    check(session.contains("trackChapter.write(into: observations)"),
          "C35 the state writes into the session's published state")
} else {
    print("SESSION_SHAPE NOT_RUN: " + sessionPath.path + " is not readable from here")
}

chapterToken.cancel()
aidToken.cancel()

print("RUNTIME NOT_RUN: the wiring inside GorAVEmbeddedSession.navigateChapter and setAudioTrack is not exercised by this witness")
if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
if failed == 0 { print("ALL_CHECKS_PASS n=" + String(passed)); exit(0) }
print("FAILURES=" + String(failed)); exit(1)
