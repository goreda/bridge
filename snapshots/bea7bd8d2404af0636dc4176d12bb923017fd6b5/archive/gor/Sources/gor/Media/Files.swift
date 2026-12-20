// Media/Files.swift
// Local files: file browser and inline file search logic.
// Uses: AppKit, PhotonFont, MusicBtn, PlayerPreviewOperations, Foundation
// Engine: both
import AppKit
import Foundation

// MARK: - FileBrowser.swift

// ================================================================
//  FileBrowserPanel - picker panel: top bar + scrollable list
// ================================================================

final class FileBrowserPanel: NSView {
    var onSelect: ((String) -> Void)?
    var onClose: (() -> Void)?
    
    private var currentPath: String = NSHomeDirectory() + "/Movies"
    private var entries: [FileEntry] = []
    private let listScroll = RowSnapScrollView()
    private var listView: FileListView?
    private let topBar = FileBrowserTopBar()
    // non-nil while showing recursive search results; goUp/goHome then
    // fall back to the plain folder view first
    private var searchQuery: String?
    override var acceptsFirstResponder: Bool { true }
    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 125: listView?.moveKeyboardSelection(by: 1)
        case 126: listView?.moveKeyboardSelection(by: -1)
        case 36, 76: listView?.activateKeyboardSelection()
        default: super.keyDown(with: event)
        }
    }
    
    private struct FileEntry {
        let name: String; let path: String; let isDir: Bool; let isPlayable: Bool
    }
    
    var onSelectFolder: ((String) -> Void)?
    
    // forwards to topBar so MenuActions' Esc monitor can check/close
    // the search field without touching the private topBar
    var isSearchPanelOpen: Bool { topBar.isSearchPanelOpen }
    @discardableResult func closeSearchPanelIfOpen() -> Bool { topBar.closeSearchPanelIfOpen() }
    @discardableResult func cancelSearchIfNeeded() -> Bool { topBar.cancelSearchIfNeeded() }
    // Cmd+F (owner order 2026-11-15): same toggle as tapping the search button.
    func toggleSearchPanelFromKey() { topBar.toggleSearchPanelFromKey() }

    /// r with the browser open (owner order 2026-11-15): identical to
    /// pressing the panel's random button - a random folder navigates, a
    /// random playable opens. Repeat presses keep drawing from the bag.
    func pressRandomFromKey() { topBar.onRandom?() }
    
    override convenience init(frame: NSRect) {
        self.init(frame: frame, initialPath: NSHomeDirectory() + "/Movies")
    }
    init(frame: NSRect, initialPath: String) {
        currentPath = initialPath
        super.init(frame: frame)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        listScroll.drawsBackground = false
        listScroll.hasVerticalScroller = false
        addSubview(listScroll)
        addSubview(topBar)
        topBar.onClose = { [weak self] in self?.onClose?() }
        topBar.onGoUp = { [weak self] in self?.goUp() }
        topBar.onHome = { [weak self] in self?.goHome() }
        topBar.onSelectCurrent = { [weak self] in
            guard let self else { return }
            self.onSelectFolder?(self.currentPath)
            // The owner of a folder-selection action closes the panel. A
            // second close here can call the same cleanup after it is gone.
        }
        topBar.onRandom = { [weak self] in
            guard let self else { return }
            let choices = self.entries.filter { $0.isDir || ($0.isPlayable && !["srt", "ass", "ssa", "vtt", "sub"].contains(($0.path as NSString).pathExtension.lowercased())) }
            guard let index = ArchiveRandom.shared.drawIndex(count: choices.count, session: "file-browser") else { return }
            ArchiveRandom.shared.addTiming(ProcessInfo.processInfo.systemUptime * 1000)
            let entry = choices[index]
            if entry.isDir { self.searchQuery = nil; self.loadPath(entry.path) }
            else { self.onSelect?(entry.path) }
        }
        topBar.onFinishEditing = { [weak self] in
            guard let self else { return }
            _ = self.window?.makeFirstResponder(self)
        }
        topBar.onSearch = { [weak self] q in self?.performSearch(q) }
        topBar.onClearSearch = { [weak self] in self?.clearSearchAndShowFolder() }
        loadPath(currentPath)
        
        listScroll.rowHeight = PhotonFont.chromeLineH + 4
    }
    required init?(coder: NSCoder) { fatalError() }
    
    override func layout() {
        super.layout()
        let barH: CGFloat = PhotonFont.chromeLineH + 4
        topBar.frame = CGRect(x: 0, y: bounds.height - barH, width: bounds.width, height: barH)
        listScroll.frame = CGRect(x: 0, y: 0, width: bounds.width, height: bounds.height - barH)
    }

    // WHY: bounds cover the whole padded video area but only topBar,
    // listScroll and row text are interactive - return nil for self so
    // empty-background clicks fall through instead of being swallowed,
    // so a double-click reaches PPController.mouseDown and toggles
    // fullscreen like anywhere else on the video.
    override func hitTest(_ point: NSPoint) -> NSView? {
        let result = super.hitTest(point)
        return result === self ? nil : result
    }
    
    private func renderEntries(_ newEntries: [FileEntry]) {
        entries = newEntries
        listView?.removeFromSuperview()
        listScroll.documentView = nil
        let lv = FileListView(width: listScroll.bounds.width > 10 ? listScroll.bounds.width : bounds.width)
        let icons: [String] = ["\u{e004}","\u{e005}","\u{e006}","\u{e007}","\u{e008}","\u{e009}","\u{e010}","\u{e011}","\u{e012}","\u{e013}","\u{e014}"]
        for (i, entry) in entries.enumerated() {
            let icon = icons[i % icons.count]
            // search results mix folders, so append the parent folder -
            // same-named hits would be indistinguishable otherwise
            let label: String
            if searchQuery != nil {
                let parent = (entry.path as NSString).deletingLastPathComponent
                let parentName = (parent as NSString).lastPathComponent
                label = icon + " " + entry.name + "  \u{b7}  " + parentName
            } else {
                label = icon + " " + entry.name
            }
            // A .torrent opens through MenuActions.streamTorrent; mpv hover
            // preview cannot decode the metadata file itself.
            let previewPath = entry.isDir || entry.path.lowercased().hasSuffix(".torrent") ? nil : entry.path
            lv.row(idx: i, title: label, isPlayable: true, previewPath: previewPath) { [weak self] in
                guard let self else { return }
                if entry.isDir {
                    self.searchQuery = nil
                    self.loadPath(entry.path)
                } else if entry.isPlayable {
                    self.onSelect?(entry.path)
                }
            }
        }
        lv.finish(scrollView: listScroll)
        listView = lv
    }
    
    private func clearDisplayedEntries() {
        entries = []
        listView?.removeFromSuperview()
        listScroll.documentView = nil
        listView = nil
    }
    func loadPath(_ path: String, preservingInlineInput: Bool = false) {
        if !preservingInlineInput { topBar.prepareForFolderNavigation() }
        let generation = nextSearchGeneration()
        clearDisplayedEntries() // no stale click or keyboard target while loading
        currentPath = path
        topBar.setPath(path)
        // Enumeration and sorting can be substantial on network/large folders.
        // Only the latest navigation may install rows on the main thread.
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let fm = FileManager.default
            let playableExts: Set<String> = ["torrent","mkv","mp4","avi","mov","m4v","webm","ts","vob","flv","crdownload","part","pdf","mp3","flac","wav","aac","ogg","opus","m4a","aiff","wma","srt","ass","ssa","vtt","sub"]
            var dirs: [FileEntry] = []
            var files: [FileEntry] = []
            if let contents = try? fm.contentsOfDirectory(atPath: path) {
                for name in contents.sorted() {
                    guard let self, self.isCurrentSearch(generation) else { return }
                    if name.hasPrefix(".") { continue }
                    let full = path + "/" + name
                    var isDir: ObjCBool = false
                    fm.fileExists(atPath: full, isDirectory: &isDir)
                    if isDir.boolValue {
                        dirs.append(FileEntry(name: name, path: full, isDir: true, isPlayable: true))
                    } else {
                        let ext = name.components(separatedBy: ".").last?.lowercased() ?? ""
                        if playableExts.contains(ext) {
                            files.append(FileEntry(name: name, path: full, isDir: false, isPlayable: true))
                        }
                    }
                }
            }
            DispatchQueue.main.async { [weak self] in
                guard let self, self.isCurrentSearch(generation) else { return }
                self.renderEntries(dirs + files)
            }
        }
    }

    // Recursive case-insensitive name search under currentPath (local
    // equivalent of Archive's search), capped against unbounded trees.
    // WHY: the enumerator's stat() calls block, so the walk runs on a
    // background queue; searchGeneration is bumped per call so a
    // superseded search discards its result instead of clobbering a
    // newer one.
    private var searchGeneration = 0
    private let searchGenerationLock = NSLock()
    private func nextSearchGeneration() -> Int {
        searchGenerationLock.lock(); defer { searchGenerationLock.unlock() }
        searchGeneration += 1
        return searchGeneration
    }
    private func isCurrentSearch(_ generation: Int) -> Bool {
        searchGenerationLock.lock(); defer { searchGenerationLock.unlock() }
        return searchGeneration == generation
    }
    
    private func performSearch(_ query: String) {
        searchQuery = query
        clearDisplayedEntries() // invalidate mounted row and keyboard actions before searching
        topBar.setPath("search: \"\(query)\" in " + (currentPath as NSString).abbreviatingWithTildeInPath)
        let myGeneration = nextSearchGeneration()
        let path = currentPath
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let fm = FileManager.default
            let playableExts: Set<String> = ["torrent","mkv","mp4","avi","mov","m4v","webm","ts","vob","flv","crdownload","part","pdf","mp3","flac","wav","aac","ogg","opus","m4a","aiff","wma","srt","ass","ssa","vtt","sub"]
            let preparedQuery = InlineFileSearchLogic.Query(query)
            var dirs: [FileEntry] = []
            var files: [FileEntry] = []
            let maxResults = 500
            
            if let enumerator = fm.enumerator(
                at: URL(fileURLWithPath: path),
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles],
                errorHandler: nil
            ) {
                for case let url as URL in enumerator {
                    // bail before the next stat() once superseded, so a
                    // stale query stops burning disk I/O
                    guard let self, self.isCurrentSearch(myGeneration) else { return }
                    if dirs.count + files.count >= maxResults { break }
                    let name = url.lastPathComponent
                    guard preparedQuery.matches(name: name) else { continue }
                    let isDir = (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory ?? false
                    if isDir {
                        dirs.append(FileEntry(name: name, path: url.path, isDir: true, isPlayable: true))
                    } else {
                        let ext = name.components(separatedBy: ".").last?.lowercased() ?? ""
                        if playableExts.contains(ext) {
                            files.append(FileEntry(name: name, path: url.path, isDir: false, isPlayable: true))
                        }
                    }
                }
            }
            dirs.sort { $0.name.lowercased() < $1.name.lowercased() }
            files.sort { $0.name.lowercased() < $1.name.lowercased() }
            let results = dirs + files
            
            DispatchQueue.main.async {
                guard let self, self.isCurrentSearch(myGeneration) else { return }
                self.renderEntries(results)
            }
        }
    }
    
    private func goUp() {
        if searchQuery != nil { searchQuery = nil; loadPath(currentPath); return }
        loadPath((currentPath as NSString).deletingLastPathComponent)
    }
    private func goHome() {
        searchQuery = nil
        loadPath("/Volumes")
    }
    
    // emptying the search field returns to the plain folder view
    // immediately (not debounced), same as Esc or re-tapping search
    fileprivate func clearSearchAndShowFolder() {
        _ = nextSearchGeneration()  // invalidate any in-flight background search
        searchQuery = nil
        loadPath(currentPath, preservingInlineInput: true)
    }
}

// ================================================================
//  FileBrowserTopBar - navigation bar: back, home, select, close,
//  floating search panel
// ================================================================
final class FileBrowserTopBar: NSView, NSTextFieldDelegate {
    var onClose: (() -> Void)?; var onGoUp: (() -> Void)?; var onHome: (() -> Void)?
    var onSelectCurrent: (() -> Void)?
    var onSearch: ((String) -> Void)?
    var onClearSearch: (() -> Void)?
    var onRandom: (() -> Void)?
    var onFinishEditing: (() -> Void)?
    
    private let closeBtn = MusicBtn("×", hover: "close")
    private let upBtn = MusicBtn("↰", hover: "back")
    private let homeBtn = MusicBtn("Δ", hover: "home")
    private let selectBtn = MusicBtn("+", hover: "select")
    private let randomBtn = MusicBtn("∞", hover: "random")
    private let searchBtn = MusicBtn("◌", hover: "search")
    private let pathLbl = NSTextField()

    private var searchField: NSTextField?
    private var editingState = InlineFileSearchEditingState()
    private var isSearchActive: Bool {
        get { editingState.isFilterActive }
        set { editingState.noteFilterActive(newValue) }
    }
    private var inlineEditing: Bool { editingState.isEditing }
    private var displayedPath = ""
    private var inlineQuery: String { editingState.query }
    private weak var priorResponder: NSResponder?
    
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        upBtn.expandsLeftToRight = true
        closeBtn.tap = { [weak self] in self?.onClose?() }
        upBtn.tap = { [weak self] in self?.onGoUp?() }
        homeBtn.tap = { [weak self] in self?.onHome?() }
        selectBtn.tap = { [weak self] in self?.onSelectCurrent?() }
        randomBtn.tap = { [weak self] in self?.onRandom?() }
        searchBtn.tap = { [weak self] in self?.handleSearchTap() }
        pathLbl.isEditable = false; pathLbl.isBordered = false
        pathLbl.drawsBackground = false
        pathLbl.textColor = NSColor.white.withAlphaComponent(0.5)
        pathLbl.font = PhotonFont.chromeNs()
        pathLbl.lineBreakMode = .byTruncatingHead
        pathLbl.addGestureRecognizer(NSClickGestureRecognizer(target: self, action: #selector(titleClicked)))
        [closeBtn, selectBtn, homeBtn, searchBtn, randomBtn, upBtn, pathLbl].forEach { addSubview($0) }
        
        addTrackingArea(NSTrackingArea(rect: .zero,
                options: [.activeAlways, .mouseMoved, .mouseEnteredAndExited, .inVisibleRect],
                owner: self, userInfo: nil))
        
        VariationBroadcaster.shared.addListener(weakLifetime: self) { [weak self] in
            guard let self, self.window != nil else { return }
            let p = VariationBroadcaster.shared.proximity(to: self, radius: 300)
            let curv = VariationBroadcaster.shared.curve(p, power: 2.0)
            let color = ScreenCaptureEngine.shared.currentColor(for: "subtitle") ?? .white
            self.pathLbl.textColor = color.withAlphaComponent(0.3 + 0.4 * CGFloat(curv))
            self.pathLbl.font = PhotonFont.chromeNsDriven(view: self, profile: .panel)
        }
    }
    required init?(coder: NSCoder) { fatalError() }
    
    // WHY: MusicBtn grows its frame during hover. upBtn expands left to
    // right from a pinned origin (no glyph shift); IconBarFit lays the
    // right row out with a constant gap between glyph ink edges, whatever
    // widths the variable font gives each glyph.

    // WHY: the bar is mostly empty space; return nil for self so clicks
    // fall through (double-click reaches fullscreen toggle), same rule
    // as FileBrowserPanel.hitTest.
    override func hitTest(_ point: NSPoint) -> NSView? {
        let result = super.hitTest(point)
        return result === self ? nil : result
    }

    override func layout() {
        super.layout()
        let h = bounds.height; let pad: CGFloat = 4
        
        // Owner 13:35: the back glyph starts exactly where the rows' folder icons start, no hover shift.
        upBtn.frame = CGRect(x: FileListRow.rowLeading, y: 0, width: upBtn.frame.width, height: h)
        let upbtnRight = upBtn.frame.maxX + pad
        
        // Right: equal gaps between glyph ink edges, measured from each button's live string.
        let rightBtns = [closeBtn, homeBtn, selectBtn, randomBtn, searchBtn] as [MusicBtn]
        let frames = IconBarFit.trailingFrames(right: bounds.width - pad, height: h, gap: IconBarFit.standardGap,
            buttons: rightBtns.map { IconBarFit.Slot(width: $0.frame.width, ink: $0.inkWidth) })
        for (btn, f) in zip(rightBtns, frames) { btn.frame = f }
        let rx = frames.last?.minX ?? (bounds.width - pad)
        
        // path label sits between the two live cursors, so hover
        // growth on either side pushes it instead of overlapping
        pathLbl.frame = CGRect(x: upbtnRight, y: 0, width: max(0, rx - upbtnRight - pad), height: h)
    }
    
    override func mouseMoved(with e: NSEvent) {
        if let winPt = window?.contentView?.convert(e.locationInWindow, from: nil) {
            VariationBroadcaster.shared.update(windowPt: winPt)
        }
    }
    
    func setPath(_ path: String) {
        displayedPath = (path as NSString).abbreviatingWithTildeInPath
        if !inlineEditing { pathLbl.stringValue = displayedPath }
    }
    // All explicit loadPath routes pass here before changing directories/generation.
    // Empty-query refresh opts out so clearing text does not dismiss its editor.
    func prepareForFolderNavigation() {
        endInlineSearch()
        liveSearchTimer?.invalidate(); liveSearchTimer = nil
        editingState.clear()
        searchBtn.setLabel("◌")
    }
    @objc private func titleClicked() { if !inlineEditing { beginInlineSearch() } }
    private func beginInlineSearch() {
        guard !inlineEditing, let host = window, host.canBecomeKey else { return }
        editingState.begin()
        priorResponder = host.firstResponder
        pathLbl.isEditable = true; pathLbl.isSelectable = true
        pathLbl.focusRingType = .none
        pathLbl.delegate = self
        pathLbl.target = self; pathLbl.action = #selector(commitSearch)
        pathLbl.stringValue = inlineQuery
        pathLbl.placeholderString = "search files, folders..."
        searchField = pathLbl
        PanelKeyOwnership.shared.register(ObjectIdentifier(self))
        host.ignoresMouseEvents = false
        if !NSApp.isActive && !NoActivate.active { NSApp.activate(ignoringOtherApps: true) }
        host.makeKeyAndOrderFront(nil)
        guard host.makeFirstResponder(pathLbl) else { endInlineSearch(); return }
        (pathLbl.currentEditor() as? NSTextView)?.selectAll(nil)
    }
    private func endInlineSearch() {
        guard inlineEditing else { return }
        liveSearchTimer?.invalidate(); liveSearchTimer = nil
        editingState.capture(text: pathLbl.stringValue)
        let host = window
        if pathLbl.currentEditor() != nil { _ = host?.makeFirstResponder(nil) }
        editingState.end()
        pathLbl.isEditable = false; pathLbl.isSelectable = false
        pathLbl.placeholderString = nil
        pathLbl.stringValue = displayedPath
        searchField = nil
        PanelKeyOwnership.shared.unregister(ObjectIdentifier(self))
        if let view = priorResponder as? NSView, view.window === host { _ = host?.makeFirstResponder(view) }
        priorResponder = nil
        if window != nil { onFinishEditing?() }
        // Browser still owns input. Its close path alone re-enables the player tap.
    }
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { endInlineSearch() }
    }
    deinit { PanelKeyOwnership.shared.unregister(ObjectIdentifier(self)) }
    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        guard inlineEditing, control === pathLbl else { return false }
        if selector == #selector(NSResponder.cancelOperation(_:)) {
            guard !textView.hasMarkedText() else { return false }
            clearInlineSearch(); return true
        }
        return false
    }
    
    var isSearchPanelOpen: Bool { inlineEditing }
    private static let liveSearchDebounce: TimeInterval = 0.25
    private var liveSearchTimer: Timer?

    private func clearInlineSearch() {
        endInlineSearch()
        editingState.clear()
        searchBtn.setLabel("◌")
        // Folder reload invalidates any already launched search generation too.
        onClearSearch?()
    }
    @discardableResult func closeSearchPanelIfOpen() -> Bool {
        guard inlineEditing else { return false }
        clearInlineSearch()
        return true
    }
    @discardableResult func cancelSearchIfNeeded() -> Bool {
        guard inlineEditing || isSearchActive else { return false }
        clearInlineSearch(); return true
    }
    func toggleSearchPanelFromKey() {
        if inlineEditing { clearInlineSearch() } else { beginInlineSearch() }
    }
    private func handleSearchTap() {
        if !inlineEditing { beginInlineSearch() }
    }
    @objc private func commitSearch() {
        guard inlineEditing else { return }
        let marked = (pathLbl.currentEditor() as? NSTextView)?.hasMarkedText() == true
        switch FileBrowserSearchGate.commitDecision(rawText: pathLbl.stringValue, hasMarkedText: marked) {
        case .ignore:
            return
        case .restoreUnfiltered:
            endInlineSearch()
            editingState.commit(text: inlineQuery)
            searchBtn.setLabel("◌")
            onClearSearch?()
        case .dispatch(let q):
            endInlineSearch()
            editingState.commit(text: inlineQuery)
            searchBtn.setLabel("●")
            onSearch?(q)
        }
    }

    // live search while the panel stays open; debounced so a keystroke
    // burst doesn't walk the filesystem per character
    func controlTextDidChange(_ obj: Notification) {
        liveSearchTimer?.invalidate()
        let marked = inlineEditing && (pathLbl.currentEditor() as? NSTextView)?.hasMarkedText() == true
        switch FileBrowserSearchGate.liveDecision(rawText: searchField?.stringValue ?? "", hasMarkedText: marked, isSearchActive: isSearchActive) {
        case .ignore:
            return
        // empty field returns to the folder view; only clears when a
        // search was actually active, so stray backspaces don't reload
        case .restoreUnfiltered:
            isSearchActive = false
            searchBtn.setLabel("◌")
            onClearSearch?()
        case .dispatch(let q):
            guard inlineEditing else { return }
            liveSearchTimer = Timer.scheduledTimer(withTimeInterval: Self.liveSearchDebounce, repeats: false) { [weak self] _ in
                guard let self, let current = self.searchField?.stringValue.trimmingCharacters(in: .whitespaces),
                      current == q else { return }
                if self.inlineEditing, (self.pathLbl.currentEditor() as? NSTextView)?.hasMarkedText() == true { return }
                self.isSearchActive = true
                self.searchBtn.setLabel("●")
                self.onSearch?(q)
            }
        }
    }
}

// ── search key decisions ────────────────────────────────────────
// Pure key-semantics core for the top bar's inline search; the AppKit
// binding maps these decisions to its timer, flag and callbacks.

enum FileBrowserLiveDecision: Equatable {
    case ignore
    case restoreUnfiltered
    case dispatch(String)
}

enum FileBrowserSearchGate {
    // Live typing: a marked composition is left untouched; an emptied field
    // restores the folder view only when a search was active, so stray
    // backspaces do not reload; anything else debounces into a dispatch.
    static func liveDecision(rawText: String, hasMarkedText: Bool, isSearchActive: Bool) -> FileBrowserLiveDecision {
        if hasMarkedText { return .ignore }
        let q = rawText.trimmingCharacters(in: .whitespaces)
        if q.isEmpty { return isSearchActive ? .restoreUnfiltered : .ignore }
        return .dispatch(q)
    }

    // Enter: a marked composition never commits; empty clears, otherwise the
    // trimmed query runs.
    static func commitDecision(rawText: String, hasMarkedText: Bool) -> FileBrowserLiveDecision {
        if hasMarkedText { return .ignore }
        let q = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        return q.isEmpty ? .restoreUnfiltered : .dispatch(q)
    }
}

// ================================================================
//  FileListRow - single row: title + size layers, hover mpv preview
// ================================================================
// One small hover button at the right end of a row (archive: favorite / delete / recover),
// drawn with the same MusicBtn as the top bars. Hidden until the pointer rests on the row.
struct FileRowAccessory {
    let glyph: String
    let hover: String
    var alwaysVisible: Bool = false
    let action: () -> Void
}

final class FileListRow: NSView {
    /// Leading inset of every row's title (icon + name); the top bar pins its back glyph to this x (owner 13:35).
    static let rowLeading: CGFloat = 0
    var action: (() -> Void)?
    private var accessoryButtons: [MusicBtn] = []
    private var accessoryReveal: DispatchWorkItem?
    // Same right inset and slot width the top bar uses for its close button, so the right-most
    // accessory sits in the close button's column.
    private static let accessoryPad: CGFloat = 4
    private static let accessorySlot: CGFloat = 32
    private static let accessoryDwell: TimeInterval = 0.45
    private var accessoryReserve: CGFloat {
        accessoryButtons.isEmpty ? 0 : Self.accessoryPad + CGFloat(accessoryButtons.count) * Self.accessorySlot + CGFloat(accessoryButtons.count - 1) * IconBarFit.standardGap
    }

    func setAccessories(_ specs: [FileRowAccessory]) {
        accessoryReveal?.cancel(); accessoryReveal = nil
        accessoryButtons.forEach { $0.removeFromSuperview() }
        accessoryButtons = specs.map { spec in
            let b = MusicBtn(spec.glyph, hover: spec.hover)
            b.tap = spec.action
            b.isHidden = !spec.alwaysVisible
            addSubview(b)
            return b
        }
        accessorySpecsAlways = specs.map { $0.alwaysVisible }
        needsLayout = true
    }
    private var accessorySpecsAlways: [Bool] = []

    private func scheduleAccessoryReveal() {
        guard !accessoryButtons.isEmpty, accessoryReveal == nil,
              accessoryButtons.contains(where: { $0.isHidden }) else { return }
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.accessoryReveal = nil
            self.accessoryButtons.forEach { $0.isHidden = false }
            self.needsLayout = true
        }
        accessoryReveal = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.accessoryDwell, execute: work)
    }

    private func hideAccessories() {
        accessoryReveal?.cancel(); accessoryReveal = nil
        for (i, b) in accessoryButtons.enumerated() where i < accessorySpecsAlways.count && !accessorySpecsAlways[i] {
            b.isHidden = true
        }
    }
    var previewPath: String?
    private var previewWork: PreviewWork?
    private var previewProcess: Process?
    private var previewSocketPath: String?
    private var previewPollToken: UUID?
    private var previewStart: DispatchWorkItem?
    private var lastPreviewSeek: TimeInterval = 0
    private static var aspectCache: [String: Double] = [:]
    private static var probedPaths = Set<String>()
    private let titleLayer = CATextLayer()
    // WHY: size text gets its own right-aligned fixed-width layer -
    // baked into the title it would be the first thing .end truncation
    // clips, which defeats showing it.
    private let sizeLayer: CATextLayer?
    private var isPlayable: Bool = false
    private var variationToken: UUID?
    // untruncated title; applyTruncatedTitle(width:) cuts the middle
    // and keeps the extension (the mkv/mp4 distinction), re-run from
    // layout() since the real width is unknown at init
    private let fullTitle: String

    init(frame: NSRect, title: String, isPlayable: Bool, sizeText: String? = nil) {
        if let sizeText, !sizeText.isEmpty {
            sizeLayer = CATextLayer()
            sizeLayer!.string = sizeText
        } else {
            sizeLayer = nil
        }
        fullTitle = title
        super.init(frame: frame)
        self.isPlayable = isPlayable
        wantsLayer = true
        
        titleLayer.contentsScale = NSScreen.main?.backingScaleFactor ?? 2
        titleLayer.isWrapped = false
        // fallback only; applyTruncatedTitle pre-shortens, and .end is
        // safer than middle if it ever cuts before layout runs
        titleLayer.truncationMode = .end
        titleLayer.foregroundColor = isPlayable ? NSColor.white.cgColor : NSColor.white.withAlphaComponent(0.28).cgColor
        titleLayer.font = PhotonFont.chromeCt()
        if titleLayer.fontSize != PhotonFont.chromeSize { titleLayer.fontSize = PhotonFont.chromeSize }
        titleLayer.string = title
        titleLayer.shadowColor = NSColor.black.cgColor
        titleLayer.shadowRadius = PPController.shadowRadius
        titleLayer.shadowOpacity = PPController.shadowOpacity
        titleLayer.shadowOffset = .zero
        layer?.addSublayer(titleLayer)
        
        if let sizeLayer {
            sizeLayer.contentsScale = titleLayer.contentsScale
            sizeLayer.isWrapped = false
            sizeLayer.alignmentMode = .right
            sizeLayer.truncationMode = .end
            // dimmer than the title (metadata, not the selection) and
            // excluded from updateFontVariation()'s hover weight
            sizeLayer.foregroundColor = NSColor.white.withAlphaComponent(isPlayable ? 0.45 : 0.22).cgColor
            sizeLayer.font = PhotonFont.chromeCt()
            if sizeLayer.fontSize != PhotonFont.chromeSize { sizeLayer.fontSize = PhotonFont.chromeSize }
            sizeLayer.shadowColor = NSColor.black.cgColor
            sizeLayer.shadowRadius = PPController.shadowRadius
            sizeLayer.shadowOpacity = PPController.shadowOpacity
            sizeLayer.shadowOffset = .zero
            layer?.addSublayer(sizeLayer)
        }
        
        if isPlayable {
            addTrackingArea(NSTrackingArea(rect: bounds, options: [.activeAlways, .mouseEnteredAndExited, .mouseMoved, .inVisibleRect], owner: self, userInfo: nil))
        }
        
        LayoutEngine.shared.addObserver(weakLifetime: self) { [weak self] in
            self?.titleLayer.font = PhotonFont.chromeCt()
            if let l = self?.titleLayer, l.fontSize != PhotonFont.chromeSize { l.fontSize = PhotonFont.chromeSize }
            self?.sizeLayer?.font = PhotonFont.chromeCt()
            if let l = self?.sizeLayer, l.fontSize != PhotonFont.chromeSize { l.fontSize = PhotonFont.chromeSize }
            self?.needsLayout = true
        }
        
        variationToken = VariationBroadcaster.shared.addListener(weakLifetime: self) { [weak self] in
            DispatchQueue.main.async { self?.updateFontVariation() }
        }
    }
    required init?(coder: NSCoder) { fatalError() }
    
    // A width change (window <-> fullscreen) must always re-fit the title; relying on AppKit to
    // call layout() after a frame change left names cut to the previous (window) width.
    override func setFrameSize(_ newSize: NSSize) {
        let widthChanged = abs(newSize.width - frame.size.width) > 0.5
        super.setFrameSize(newSize)
        if widthChanged { needsLayout = true }
    }

    override func layout() {
        super.layout()
        let h = bounds.height; let padLeft: CGFloat = Self.rowLeading; let padRight: CGFloat = 12 + accessoryReserve
        // Accessories: equal ink gaps (IconBarFit), same system as the top bar.
        let aFrames = IconBarFit.trailingFrames(right: bounds.width - Self.accessoryPad,
            height: PhotonFont.chromeLineH, gap: IconBarFit.standardGap,
            buttons: accessoryButtons.reversed().map { IconBarFit.Slot(width: $0.frame.width, ink: $0.inkWidth) })
        for (b, f) in zip(accessoryButtons.reversed(), aFrames) {
            b.frame = f.offsetBy(dx: 0, dy: (h - PhotonFont.chromeLineH) / 2)
        }
        if let sizeLayer {
            // fixed-width slot pinned to the right edge, sized to the
            // current string with a floor/ceiling so it never clips or
            // jumps between rows
            let sizeText = (sizeLayer.string as? String) ?? ""
            let sizeWidth = min(140, max(56, sizeText.size(withAttributes: [.font: PhotonFont.chromeNs()]).width + 4))
            sizeLayer.frame = CGRect(x: bounds.width - padRight - sizeWidth, y: (h - PhotonFont.chromeLineH) / 2,
                                      width: sizeWidth, height: PhotonFont.chromeLineH)
            let gap: CGFloat = 10
            let titleWidth = max(0, bounds.width - padLeft - padRight - sizeWidth - gap)
            titleLayer.frame = CGRect(x: padLeft, y: (h - PhotonFont.chromeLineH) / 2, width: titleWidth, height: PhotonFont.chromeLineH)
        } else {
            titleLayer.frame = CGRect(x: padLeft, y: (h - PhotonFont.chromeLineH) / 2, width: bounds.width - padLeft - padRight, height: PhotonFont.chromeLineH)
        }
        applyTruncatedTitle(width: titleLayer.frame.width)
    }

    // Shortens fullTitle to fit `width`, cutting only the middle so the
    // file extension (the mkv/mp4 distinction) always survives at the end
    // — "Satantango (1994) USA Arbelos Blu...mkv" instead of .end
    // truncation's "Satantango (1994) USA Arbelos Blu..." with no
    // extension at all. No-ops (leaves fullTitle as-is) when it already
    // fits, so short names are never touched.
    private func applyTruncatedTitle(width: CGFloat) {
        guard width > 0 else { return }
        let attrs: [NSAttributedString.Key: Any] = [.font: PhotonFont.chromeNs()]
        guard fullTitle.size(withAttributes: attrs).width > width else {
            titleLayer.string = fullTitle
            return
        }

        // Extension = substring after the last '.', kept whole and always
        // shown; everything before it is the part that gives up characters.
        // No '.' at all (rare — an extensionless name) just falls back to
        // shortening the whole string with no suffix carve-out.
        let ext: String
        let stem: String
        if let dot = fullTitle.range(of: ".", options: .backwards) {
            ext = String(fullTitle[dot.lowerBound...])   // includes the "."
            stem = String(fullTitle[..<dot.lowerBound])
        } else {
            ext = ""
            stem = fullTitle
        }

        let ellipsis = "…"
        let ellipsisWidth = ellipsis.size(withAttributes: attrs).width
        let extWidth = ext.size(withAttributes: attrs).width
        let headBudget = width - ellipsisWidth - extWidth
        guard headBudget > 0 else {
            // Pathologically narrow row — extension alone barely fits.
            // Fall back to plain .end truncation rather than producing an
            // empty/negative-width head.
            titleLayer.string = fullTitle
            return
        }

        // Binary search the longest stem prefix (in characters) that fits
        // headBudget — cheaper than measuring one character at a time for
        // long titles, and titles here are short enough (a few hundred
        // chars at most) that correctness matters more than micro-cost.
        let stemChars = Array(stem)
        var lo = 0, hi = stemChars.count
        while lo < hi {
            let mid = (lo + hi + 1) / 2
            let candidate = String(stemChars[..<mid])
            if candidate.size(withAttributes: attrs).width <= headBudget {
                lo = mid
            } else {
                hi = mid - 1
            }
        }
        // WHY: trim only trailing whitespace before the ellipsis - the
        // leading "  " prefix every row title carries must survive, or
        // truncated rows render flush against the row edge while short
        // rows stay padded.
        var head = String(stemChars[..<lo])
        while head.hasSuffix(" ") { head.removeLast() }
        titleLayer.string = head.isEmpty ? fullTitle : "\(head)\(ellipsis)\(ext)"
    }
    
    override func mouseMoved(with e: NSEvent) {
        if let winPt = window?.contentView?.convert(e.locationInWindow, from: nil) {
            VariationBroadcaster.shared.update(windowPt: winPt)
        }
        updateFontVariation()
        // I43: preview seeks capped at 10Hz, geometry in the same IPC command
        guard let socketPath = previewSocketPath,
              FileManager.default.fileExists(atPath: socketPath) else { return }
        guard bounds.width > 0 else { return }
        let x = convert(e.locationInWindow, from: nil).x
        let progress = max(0, min(1, Double(x / bounds.width))) * 100
        let now = Date().timeIntervalSince1970
        guard now - lastPreviewSeek >= 0.1 else { return }
        lastPreviewSeek = now
        updatePreviewPosition(mouse: NSEvent.mouseLocation, seekPercent: progress)
    }
    
    // One teardown for every path that ends a hover (exit, click, deinit,
    // re-entry). PreviewGuard.terminate asks mpv to quit over its IPC
    // socket, closes the EOF lifeline, then escalates SIGTERM -> SIGKILL
    // off the main thread: a preview never outlives its hover.
    private func stopPreview() {
        previewStart?.cancel()
        previewStart = nil
        lastPreviewSeek = 0
        previewPollToken = nil
        if let process = previewProcess {
            let socketPath = previewSocketPath
            PreviewGuard.terminate(process, gracefulQuit: socketPath.map { path in
                { HoverPreviewTransport.quit(socketPath: path) }
            })
        }
        previewWork?.cancel(); previewWork = nil
        previewProcess = nil
        previewSocketPath = nil
    }

    override func mouseExited(with e: NSEvent) {
        hideAccessories()
        updateFontVariation()
        stopPreview()
    }
    
    private func updateFontVariation() {
        let p = verticalProximity(to: self, radius: 180)
        if p <= 0 {
            // mouse far: audio still drives wght (audioBlend(0) = smoothAudio*0.85)
            let wght = 100.0 + 200.0 * Double(VariationBroadcaster.shared.audioBlend(0))
            let font = PhotonFont.chromeCt(wght: wght, SIZE: PhotonFont.chromeSize * 0.85)
            if (titleLayer.font as AnyObject?) !== (font as AnyObject) {
                PhotonFont.setIfChanged(font, on: titleLayer)
            }
            let color = NSColor.white.withAlphaComponent(0.28).cgColor
            if titleLayer.foregroundColor != color { titleLayer.foregroundColor = color }
            return
        }
        let curv = VariationBroadcaster.shared.curve(p, power: 2.0)
        let alpha: CGFloat = 0.28 + 0.72 * CGFloat(curv)
        let font = PhotonFont.chromeCtDriven(view: self, profile: .row)
        if (titleLayer.font as AnyObject?) !== (font as AnyObject) {
            PhotonFont.setIfChanged(font, on: titleLayer)
        }
        let color = NSColor.white.withAlphaComponent(alpha).cgColor
        if titleLayer.foregroundColor != color { titleLayer.foregroundColor = color }
    }

    private func verticalProximity(to view: NSView, radius: CGFloat) -> CGFloat {
        guard let win = view.window else { return 0 }
        let center = view.convert(NSPoint(x: 0, y: view.bounds.midY), to: win.contentView)
        let dy = abs(VariationBroadcaster.shared.mouseWindowPt.y - center.y)
        return max(0, min(1, 1.0 - dy / radius))
    }
    
    // WHY: mirror mouseDown's clickable-width test so a point on the
    // blank space past the title returns nil and falls through (e.g.
    // double-click reaches RowSnapScrollView) instead of being consumed
    // and silently dropped.
    override func hitTest(_ point: NSPoint) -> NSView? {
        let local = convert(point, from: superview)
        for b in accessoryButtons where !b.isHidden && b.frame.contains(local) { return b }
        let pad: CGFloat = 12
        let titleText = (titleLayer.string as? String) ?? ""
        let textWidth = titleText.size(withAttributes: [.font: PhotonFont.chromeNs()]).width
        let clickableWidth = min(textWidth, titleLayer.frame.width)
        guard local.x >= pad, local.x <= pad + clickableWidth else { return nil }
        return super.hitTest(point)
    }

    override func mouseDown(with e: NSEvent) {
        // activation only on the title's rendered width (capped at the
        // slot), same left pad as layout() - blank space does nothing
        let clickX = convert(e.locationInWindow, from: nil).x
        let pad: CGFloat = 12
        let titleText = (titleLayer.string as? String) ?? ""
        let textWidth = titleText.size(withAttributes: [.font: PhotonFont.chromeNs()]).width
        let clickableWidth = min(textWidth, titleLayer.frame.width)
        guard clickX >= pad, clickX <= pad + clickableWidth else { return }
        stopPreview()
        action?()
    }
    
    // One background serial channel for preview commands. No shell or nc
    // subprocesses on cursor movement; keep UI events off socket I/O.
    private static let previewIPCQueue = DispatchQueue(label: "gor.preview.ipc", qos: .utility)
    private var previewAspect: Double = 16.0/9.0
    
    // I43: preview mpv launches only after a 125ms hover delay
    override func mouseEntered(with e: NSEvent) {
        scheduleAccessoryReveal()
        updateFontVariation()
        stopPreview() // idempotent; clears any stale or cap-evicted preview state
        let work = DispatchWorkItem { [weak self] in self?.startPreview() }
        previewStart = work
        DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(125), execute: work)
    }

    private func startPreview() {
        previewStart = nil
        guard previewProcess == nil, let path = previewPath,
              let appDelegate = NSApp.delegate as? AppDelegate,
              let screen = NSScreen.main,
              let overlayWin = appDelegate.overlayWin else { return }

        let socketPath = "/tmp/preview_mpv_\(UUID().uuidString).sock"
        previewSocketPath = socketPath
        previewAspect = Self.aspectCache[path] ?? 16.0 / 9.0
        let geo = calcPreviewGeometry(mouse: NSEvent.mouseLocation,
                                      screen: screen, overlayWin: overlayWin)

        let previewMpv = Process()
        // vendorPath: resolved vendored path, or the conventional sibling
        // path on a miss (logged); the do/catch run() below degrades preview.
        previewMpv.executableURL = URL(fileURLWithPath: GORResources.vendorPath("mpv/bin/mpv"))
        // PreviewGuard owns the one argument list: it carries
        // --macos-app-activation-policy=prohibited, so a preview helper
        // never takes a Dock icon (the main playback spawn already does).
        previewMpv.arguments = PreviewGuard.arguments(geometry: geo, socketPath: socketPath, path: path)
        let work = PreviewWork(); previewWork = work
        let token = UUID(); previewPollToken = token
        PreviewGuard.log = Self.appendPreviewDiag
        PreviewGuard.launch(previewMpv, work: work) { [weak self] success in
            DispatchQueue.main.async {
                guard let self, self.previewPollToken == token, !work.isCancelled else {
                    if success { PreviewGuard.terminate(previewMpv) }; return
                }
                guard success else { self.previewSocketPath = nil; self.previewWork = nil; return }
                self.previewProcess = previewMpv
            }
        }
        guard !Self.probedPaths.contains(path) else { return }
        if Self.probedPaths.count >= 256 { Self.probedPaths.removeAll(keepingCapacity: true) }
        Self.probedPaths.insert(path)
        // I43: one ffprobe attempt per path, aspect cached; never a
        // process per IPC retry or mouse move.
        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard !work.isCancelled else { return }
            let probe = Process()
            guard work.attach(probe) else { return }
            let probePath = [GORResources.vendorPath("ffmpeg/bin/ffprobe"), "/opt/homebrew/bin/ffprobe", "/usr/local/bin/ffprobe"]
                .first(where: { FileManager.default.isExecutableFile(atPath: $0) })
            guard let probePath else { return }
            probe.executableURL = URL(fileURLWithPath: probePath)
            probe.arguments = ["-v", "error", "-select_streams", "v:0",
                               "-show_entries", "stream=width,height", "-of", "csv=p=0", "--", path]
            let out = Pipe()
            probe.standardOutput = out
            probe.standardError = FileHandle.nullDevice
            guard !work.isCancelled else { return }
            do { try probe.run() } catch { return }
            if work.isCancelled { PreviewGuard.terminate(probe); return }
            // Deadline closes a blocked read as well as an unresponsive child.
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 0.8) {
                if probe.isRunning { PreviewGuard.terminate(probe) }
            }
            let data: Data
            do {
                let handle = out.fileHandleForReading
                let fd = handle.fileDescriptor
                let flags = fcntl(fd, F_GETFL)
                guard flags >= 0, fcntl(fd, F_SETFL, flags | O_NONBLOCK) >= 0 else { PreviewGuard.terminate(probe); return }
                defer { _ = fcntl(fd, F_SETFL, flags) }
                let deadline = ProcessInfo.processInfo.systemUptime + 0.8
                var collected = Data(), buffer = [UInt8](repeating: 0, count: 1024)
                while true {
                    guard !work.isCancelled, ProcessInfo.processInfo.systemUptime < deadline else { PreviewGuard.terminate(probe); return }
                    let n = read(fd, &buffer, min(buffer.count, 4097 - collected.count))
                    if n == 0 { break }
                    if n < 0 {
                        if errno == EINTR { continue }
                        if errno == EAGAIN || errno == EWOULDBLOCK { usleep(5_000); continue }
                        PreviewGuard.terminate(probe); return
                    }
                    collected.append(contentsOf: buffer.prefix(n))
                    guard collected.count <= 4096 else { PreviewGuard.terminate(probe); return }
                }
                data = collected
            }
            probe.waitUntilExit()
            let values = String(data: data, encoding: .utf8)?
                .split(separator: "\n").first?.split(separator: ",") ?? []
            guard probe.terminationStatus == 0, values.count >= 2,
                  let width = Double(values[0]), let height = Double(values[1]),
                  width.isFinite, height.isFinite, width > 0, height > 0,
                  (width / height).isFinite, width / height > 0 else { return }
            DispatchQueue.main.async {
                guard let self, self.previewPollToken == token else { return }
                self.previewAspect = width / height
                if Self.aspectCache.count >= 256 && Self.aspectCache[path] == nil { Self.aspectCache.removeAll(keepingCapacity: true) }
                Self.aspectCache[path] = self.previewAspect
                self.updatePreviewPosition(mouse: NSEvent.mouseLocation)
            }
        }
    }

    private func calcPreviewGeometry(mouse: NSPoint, screen: NSScreen, overlayWin: NSWindow) -> String {
        let scale = screen.backingScaleFactor
        let scrH = screen.frame.height
        let previewW = Int(320 * scale)
        let aspect = previewAspect.isFinite && previewAspect >= 0.01 && previewAspect <= 100 ? previewAspect : 16.0 / 9.0
        let previewH = Int(Double(previewW) / aspect)
        
        let winMinX = Int(overlayWin.frame.minX * scale)
        let winMaxX = Int(overlayWin.frame.maxX * scale)
        let winMinY = Int((scrH - overlayWin.frame.maxY) * scale)
        let winMaxY = Int((scrH - overlayWin.frame.minY) * scale)
        
        let mousePixX = Int(mouse.x * scale)
        let mousePixY = Int((scrH - mouse.y) * scale)
        
        var pxX = mousePixX - previewW
        var pxY = mousePixY
        
        if pxX < winMinX { pxX = mousePixX }
        if pxX + previewW > winMaxX { pxX = winMaxX - previewW }
        if pxY + previewH > winMaxY { pxY = mousePixY - previewH }
        if pxY < winMinY { pxY = winMinY }
        
        return "\(previewW)x\(previewH)+\(pxX)+\(pxY)"
    }
    
    private func updatePreviewPosition(mouse: NSPoint, seekPercent: Double? = nil) {
        guard let socketPath = previewSocketPath,
              FileManager.default.fileExists(atPath: socketPath),
              let screen = NSScreen.main,
              let overlayWin = (NSApp.delegate as? AppDelegate)?.overlayWin else { return }
        
        let geo = calcPreviewGeometry(mouse: mouse, screen: screen, overlayWin: overlayWin)
        previewWork?.sendLatest {
            PlayerPreviewOperations.update(socket:socketPath,geometry:geo,seekPercent:seekPercent)
        }
    }
    
    deinit {
        stopPreview()
        if let token = variationToken {
            VariationBroadcaster.shared.removeListener(token)
        }
    }

    // Preview spawn/exit counts land in the existing bounded gor_diag.log;
    // no new file, same cap as every other diagnostic record.
    private static func appendPreviewDiag(_ line: String) {
        let f = DateFormatter(); f.dateFormat = "HH:mm:ss"
        let text = line.replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "\r", with: " ")
        let data = Data((f.string(from: Date()) + " " + text + "\n").utf8)
        _ = BoundedDiskWriter.append(data, to: URL(fileURLWithPath: StagedRunPaths.tmp("/tmp/gor_diag.log")), cap: SharedDiagnosticRecord.cap)
    }
}

// ================================================================
//  FileListView - scroll content: batched row construction
// ================================================================
final class FileListView: NSView {
    private let rowH: CGFloat = PhotonFont.chromeLineH + 4
    private struct RowData {
        let title: String, isPlayable: Bool
        let previewPath: String?, sizeText: String?
        let accessories: [FileRowAccessory]
        let action: () -> Void
    }
    private var rowData: [RowData] = []
    private var keyboardSelection: Int?
    func moveKeyboardSelection(by delta: Int) {
        guard !rowData.isEmpty else { return }
        keyboardSelection = min(rowData.count - 1, max(0, (keyboardSelection ?? (delta > 0 ? -1 : rowData.count)) + delta))
        guard let index = keyboardSelection else { return }
        scrollToVisible(CGRect(x: 0, y: CGFloat(index) * rowH, width: bounds.width, height: rowH))
        if let scrollView { tileVisible(in: scrollView.contentView.bounds) }
        updateKeyboardSelection()
    }
    func activateKeyboardSelection() {
        guard let index = keyboardSelection, rowData.indices.contains(index) else { return }
        rowData[index].action()
    }
    private func updateKeyboardSelection() {
        for (index, row) in visibleRows {
            row.wantsLayer = true
            row.layer?.backgroundColor = index == keyboardSelection
                ? NSColor.white.withAlphaComponent(0.12).cgColor : NSColor.clear.cgColor
        }
    }
    private var visibleRows: [Int: FileListRow] = [:]
    private weak var scrollView: NSScrollView?

    init(width: CGFloat) {
        super.init(frame: CGRect(x: 0, y: 0, width: max(width, 100), height: 800))
        autoresizingMask = [.width]
    }
    required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    
    func row(idx: Int, title: String, isPlayable: Bool, previewPath: String? = nil,
             sizeText: String? = nil, accessories: [FileRowAccessory] = [],
             action: @escaping () -> Void) {
        rowData.append(RowData(title: title, isPlayable: isPlayable,
                               previewPath: previewPath, sizeText: sizeText,
                               accessories: accessories, action: action))
    }

    @objc private func scrollChanged() {
        guard let scrollView else { return }
        tileVisible(in: scrollView.contentView.bounds)
    }

    private func tileVisible(in visibleRect: CGRect) {
        let start = max(0, Int(floor(visibleRect.minY / rowH)) - 2)
        let end = min(rowData.count, Int(ceil(visibleRect.maxY / rowH)) + 3)
        let wanted = start..<max(start, end)
        for index in Array(visibleRows.keys) where !wanted.contains(index) {
            visibleRows.removeValue(forKey: index)?.removeFromSuperview()
        }
        for index in wanted where visibleRows[index] == nil {
            let data = rowData[index]
            let row = FileListRow(frame: CGRect(x: 0, y: CGFloat(index) * rowH,
                                                width: bounds.width, height: rowH),
                                  title: data.title, isPlayable: data.isPlayable,
                                  sizeText: data.sizeText)
            row.previewPath = data.previewPath
            if !data.accessories.isEmpty { row.setAccessories(data.accessories) }
            if data.isPlayable { row.action = data.action }
            row.autoresizingMask = [.width]
            addSubview(row)
            visibleRows[index] = row
        }
        updateKeyboardSelection()
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        // Re-stretch the visible rows right away; do not wait for a later layout pass.
        for row in visibleRows.values where abs(row.frame.width - newSize.width) > 0.5 {
            row.frame.size.width = newSize.width
        }
        needsLayout = true
    }

    override func layout() {
        super.layout()
        for row in visibleRows.values where row.frame.width != bounds.width {
            row.frame.size.width = bounds.width
        }
        if let scrollView { tileVisible(in: scrollView.contentView.bounds) }
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let result = super.hitTest(point)
        return result === self ? nil : result
    }

    func finish(scrollView: NSScrollView) {
        frame.size.height = max(CGFloat(rowData.count) * rowH + 8, scrollView.bounds.height + 1)
        frame.size.width = scrollView.contentView.bounds.width
        self.scrollView = scrollView
        scrollView.contentView.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(self, selector: #selector(scrollChanged),
            name: NSView.boundsDidChangeNotification, object: scrollView.contentView)
        scrollView.documentView = self
        scrollView.contentView.setBoundsOrigin(NSPoint(x: 0, y: 0))
        tileVisible(in: scrollView.contentView.bounds)
    }

    deinit { NotificationCenter.default.removeObserver(self) }

}

// ================================================================
//  RowSnapScrollView - scroll view with row-height snap + click-through
// ================================================================
class RowSnapScrollView: NSScrollView {
    var rowHeight: CGFloat = 44
    private var scrollAccum: CGFloat = 0
    
    // WHY: NSScrollView never resizes documentView's width on its own -
    // pin it to the clip width every pass, which drives the row
    // re-stretch chain in FileListView/FileListRow layout().
    override func layout() {
        super.layout()
        if let doc = documentView, doc.frame.width != contentView.bounds.width {
            doc.frame.size.width = contentView.bounds.width
        }
    }
    
    override func scrollWheel(with event: NSEvent) {
        guard rowHeight > 0 else {
            super.scrollWheel(with: event)
            return
        }
        
        if event.phase == .began {
            scrollAccum = 0
        }
        
        if event.phase == .changed || event.momentumPhase == .changed {
            scrollAccum += event.scrollingDeltaY
            
            if abs(scrollAccum) >= rowHeight {
                let steps = round(scrollAccum / rowHeight)
                let moveY = steps * rowHeight
                scrollAccum = scrollAccum - moveY
                
                var newOrigin = contentView.bounds.origin
                newOrigin.y -= moveY
                
                if let docView = documentView {
                    let maxY = max(0, docView.frame.height - contentSize.height)
                    newOrigin.y = min(maxY, max(0, newOrigin.y))
                }
                
                NSAnimationContext.runAnimationGroup { ctx in
                    ctx.duration = 0.12
                    contentView.animator().setBoundsOrigin(newOrigin)
                }
            }
        } else if event.phase == .ended || event.phase == .cancelled {
            scrollAccum = 0
            if let docView = documentView {
                let offsetY = contentView.bounds.origin.y
                let snappedY = round(offsetY / rowHeight) * rowHeight
                let maxY = max(0, docView.frame.height - contentSize.height)
                let clampedY = min(maxY, max(0, snappedY))
                
                NSAnimationContext.runAnimationGroup { ctx in
                    ctx.duration = 0.15
                    contentView.animator().setBoundsOrigin(NSPoint(x: 0, y: clampedY))
                }
            }
        } else {
            super.scrollWheel(with: event)
        }
    }
    
    // WHY: empty list background should behave like empty video space -
    // a genuine double-click toggles fullscreen via the same mpv IPC
    // command (see MenuActions.menuFullscreen); single clicks pass to
    // super for the drag-to-move gesture.
    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 {
            (NSApp.delegate as? AppDelegate)?.controller?.ipcCommand(#"{"command":["cycle","fullscreen"]}"#)
            return
        }
        super.mouseDown(with: event)
    }

    override func mouseDragged(with event: NSEvent) {
        (NSApp.delegate as? AppDelegate)?.moveMpv(dx: event.deltaX, dy: event.deltaY)
    }
    
    override func mouseUp(with event: NSEvent) {
        (NSApp.delegate as? AppDelegate)?.resetMpvPositionCache()
        super.mouseUp(with: event)
    }
}

// MARK: - InlineFileSearchLogic.swift

enum InlineFileSearchLogic {
    struct Query {
        private let folded: String
        init(_ text: String) {
            folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
        }
        func matches(name: String) -> Bool {
            folded.isEmpty || name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX")).contains(folded)
        }
    }
    static func matches(name: String, query: String) -> Bool { Query(query).matches(name: name) }
    static func filteredNames(_ names: [String], query: String) -> [String] {
        let prepared = Query(query)
        return names.filter { prepared.matches(name: $0) }
    }
}

struct InlineFileSearchEditingState {
    private(set) var isEditing = false
    private(set) var query = ""
    private(set) var isFilterActive = false
    mutating func begin() { isEditing = true }
    mutating func capture(text: String) { query = text }
    mutating func end() { isEditing = false }
    mutating func end(text: String) { capture(text: text); end() }
    mutating func commit(text: String) {
        end(text: text)
        isFilterActive = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    mutating func clear() { isEditing = false; query = ""; isFilterActive = false }
    mutating func noteFilterActive(_ active: Bool) { isFilterActive = active }
}
