// Media/Music.swift
// Music: panel, controller, mode controller and row label.
// Uses: AppKit, Foundation, PhotonFont, MusicBtn, App, GORResources, QuitChildKiller, CoreGraphics, CoreImage, Darwin, IOKit, QuartzCore, UI, Player, Picture, Camera
// Engine: both
import AppKit
import Foundation
import CoreGraphics
import CoreImage
import Darwin
import IOKit
import QuartzCore

// MARK: - MusicPanel.swift

// ================================================================
//  DraggableScrollView - scroll view that drag-moves the window
// ================================================================

private class DraggableScrollView: NSScrollView {
    override func mouseDragged(with event: NSEvent) {
        (NSApp.delegate as? AppDelegate)?.moveMpv(dx: event.deltaX, dy: event.deltaY)
    }
    override func mouseUp(with event: NSEvent) {
        (NSApp.delegate as? AppDelegate)?.resetMpvPositionCache()
        super.mouseUp(with: event)
    }
}

// ================================================================
//  MusicPanel - panel root: screen stack, list, bars
// ================================================================

final class MusicPanel: NSView {

    weak var controller: MusicController?
    var onClose: (() -> Void)?
    
    weak var sidebarRef: SidebarUI?
    var onScreenChange: ((Bool) -> Void)?

    enum Screen {
        case menu
        case library([MusicItem])
        case results(String, [MusicItem])
        case tracks(Int, String, String?, [TrackItem], String)
        case info(Int, String, String)
        case queue([QueueItem], Int)
        case playlist(Playlist)
        case localItems(String, String, [[String: Any]])  // path, name, items
        case localAlbum(String, String, [[String: Any]], String?)  // path, name, tracks, cover
    }

    private var stack: [Screen] = [.menu]
    private var currentScreen: Screen { stack.last ?? .menu }

    private let topBar     = MusicTopBar()

    // Cmd+F entry point: the top bar's openSearchPanel already toggles.
    func toggleSearchFromKey() { topBar.openSearchPanel() }
    private let listScroll = RowSnapScrollView()
    private let botBar     = MusicBotBar()
    private var listView: MusicListView?

    private var launchError: String?
    private var allLibrary: [MusicItem] = []
    private var playlists:  [Playlist]  = []
    private var localLibraries: [[String: Any]] = []

    // Multi-select
    private var selectedIndices: Set<Int> = []
    
    private var searchQuery: String = ""
    private var lastNowPlayingTitle: String = ""
    
    private var hoverCoverTimer: Timer?
    
    var onHoverCover: ((String) -> Void)?
    var onHoverCoverEnd: (() -> Void)?
    

    // ── init ─────────────────────────────────────────────────────

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        // Transparent — album art shows through
        
        registerForDraggedTypes([.fileURL])

        listScroll.drawsBackground = false
        listScroll.hasVerticalScroller = false
        listScroll.autohidesScrollers = true
        listScroll.verticalScroller?.alphaValue = 0.2

        addSubview(listScroll)
        addSubview(botBar)
        addSubview(topBar)

        topBar.onBack   = { [weak self] in self?.goBack() }
        topBar.onClose  = { [weak self] in self?.onClose?() }
        topBar.onSearch = { [weak self] q in self?.doSearch(q) }
        topBar.onLiveSearch = { [weak self] q in self?.doSearch(q) }
        topBar.onAdd    = { [weak self] in self?.actionAdd() }
        topBar.onInfo   = { [weak self] in self?.actionInfo() }
        topBar.onNewPl  = { [weak self] in self?.actionNewPlaylist() }

        botBar.onPrev      = { [weak self] in self?.controller?.prev() }
        botBar.onPlayPause = { [weak self] in self?.playOrPauseSelection() }
        botBar.onNext      = { [weak self] in self?.controller?.next() }
        botBar.onQueue     = { [weak self] in self?.showQueue() }
        botBar.onQueueSel  = { [weak self] in self?.queueSelection() }
        botBar.onDataMode = { [weak self] in self?.toggleDataMode() }
        
        LayoutEngine.shared.addObserver(weakLifetime: self) { [weak self] in
            self?.needsLayout = true
            self?.render()
        }
        addTrackingArea(NSTrackingArea(rect: .zero,
            options: [.activeAlways, .mouseMoved, .mouseEnteredAndExited, .inVisibleRect],
            owner: self, userInfo: nil))
    }
    required init?(coder: NSCoder) { fatalError() }

    // ── layout ────────────────────────────────────────────────────

    private let barH = PhotonFont.chromeLineH

    override func layout() {
        super.layout()
        guard bounds.width > 10 else { return }
        let w = bounds.width; let h = bounds.height
        topBar.frame     = CGRect(x: 0, y: h - barH, width: w, height: barH)
        botBar.frame     = CGRect(x: 0, y: 0,        width: w, height: barH)
        listScroll.frame = CGRect(x: 0, y: barH,     width: w, height: h - barH * 1.985)
        if listView == nil, controller != nil { render() }
    }
    
    override func mouseDragged(with event: NSEvent) {
        let loc = convert(event.locationInWindow, from: nil)
        if !botBar.frame.contains(loc) {
            (NSApp.delegate as? AppDelegate)?.moveMpv(dx: event.deltaX, dy: event.deltaY)
        }
    }

    override func mouseUp(with event: NSEvent) {
        (NSApp.delegate as? AppDelegate)?.resetMpvPositionCache()
        super.mouseUp(with: event)
    }
    
    override func mouseMoved(with e: NSEvent) {
        if let winPt = window?.contentView?.convert(e.locationInWindow, from: nil) {
            VariationBroadcaster.shared.update(windowPt: winPt)
        }
    }
    
    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation { .copy }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        guard let items = sender.draggingPasteboard.pasteboardItems else { return false }
        for item in items {
            guard let str = item.string(forType: .fileURL),
                  let url = URL(string: str) else { continue }
            let ext = url.pathExtension.lowercased()
            let subExts: Set<String> = ["srt","ass","ssa","vtt","sub"]
            let videoExts: Set<String> = ["mkv","mp4","avi","mov","m4v","webm","ts","flv"]
            if subExts.contains(ext) {
                // subtitle - send to mpv
                if let ctrl = self.superview as? PPController {
                    PlayerMediaFileCommands(transport: ctrl).addSubtitle(url.path)
                }
                return true
            } else if videoExts.contains(ext) {
                // video - leave music mode, open the file
                if let ctrl = self.superview as? PPController {
                    ctrl.iptvChannelTitle = ""
                    PlayerMediaFileCommands(transport: ctrl).loadFile(url.path)
                }
                return true
            }
        }
        return false
    }

    // ── bind ──────────────────────────────────────────────────────

    func bind(controller: MusicController) {
        self.controller = controller
        controller.onLaunchError = { [weak self] message in
            guard let self else { return }
            self.launchError = message
            if case .menu = self.currentScreen { self.render() }
        }

        controller.onMenu = { [weak self] pls, libCount, _ in
            guard let self else { return }
            self.playlists = pls
            if case .menu = self.currentScreen {
                self.render()
            }
            self.botBar.setDataMode(self.controller?.currentDataMode ?? "")
        }

        controller.onResults = { [weak self] items, source in
            guard let self else { return }
            let onResultsScreen: Bool = { if case .results = self.currentScreen { return true }; return false }()
            switch MusicResultsRouting.decide(source, currentQuery: self.searchQuery, onResultsScreen: onResultsScreen) {
            case .updateLibrary:
                self.allLibrary = items
                switch self.currentScreen {
                case .library:
                    self.replaceTop(.library(items))
                case .menu:
                    self.render()  // only update the count, don't auto-advance
                default:
                    break
                }
            case .showSearch:
                self.lastSearchReplied = true
                self.replaceTop(.results(self.searchQuery, items))
            case .drop:
                break
            }
        }

        controller.onTracks = { [weak self] idx, title, cover, tracks, source in
            self?.push(.tracks(idx, title, cover, tracks, source))
        }

        controller.onInfo = { [weak self] idx, title, text in
            self?.push(.info(idx, title, text))
        }

        controller.onQueue = { [weak self] items, cur in
            guard let self else { return }
            if case .queue = self.currentScreen { self.replaceTop(.queue(items, cur)) }
            self.botBar.setQueueCount(items.count)
        }

        controller.onNowPlaying = { [weak self] title, source, trackN in
            guard let self else { return }
            self.lastNowPlayingTitle = title
            self.botBar.setTitle(title)
            self.botBar.setPlaying(true)
            // update the selected track and re-render
            self.selectedIndices = [trackN]
            if case .tracks = self.currentScreen {
                self.render()
            }
            if case .localAlbum = self.currentScreen {
                self.render()
            }
        }

        // onStatus: use the mpv title only while lastNowPlayingTitle is empty
        controller.onStatus = { [weak self] title, _, _, paused, _ in
            guard let self else { return }
            if self.lastNowPlayingTitle.isEmpty && !title.isEmpty {
                self.botBar.setTitle(title)
            } else if !self.lastNowPlayingTitle.isEmpty {
                self.botBar.setTitle(self.lastNowPlayingTitle)
            }
            self.botBar.setPlaying(!paused)
        }

        controller.onPlaylists = { [weak self] pls in
            guard let self else { return }
            self.playlists = pls
            // re-render when the current screen is menu or playlist
            if case .menu = self.currentScreen {
                self.render()
            }
        }
        
        controller.onLocalLibraries = { [weak self] libs in
            guard let self else { return }
            self.localLibraries = libs
            if case .menu = self.currentScreen {
                self.render()
            }
        }
        
        controller.onLocalItems = { [weak self] path, name, items in
            self?.push(.localItems(path, name, items))
        }
        
        botBar.setDataMode(controller.currentDataMode)
        
        controller.localList()

        controller.requestMenu()
        
        // bind scrollTarget - the seekBar drives scrolling
        sidebarRef?.scrollTarget = listScroll
        
        NotificationCenter.default.addObserver(
            forName: NSScrollView.didLiveScrollNotification,
            object: listScroll,
            queue: .main
        ) { [weak self] _ in
            self?.updateScrollProgress()
        }
        
        listScroll.rowHeight = PhotonFont.chromeLineH + 4 + 1

    }

    private func updateScrollProgress() {
        guard let docView = listScroll.documentView else { return }
        let contentH  = docView.frame.height
        let visibleH  = listScroll.contentSize.height
        let scrollable = contentH - visibleH
        guard scrollable > 0 else {
            sidebarRef?.setScrollProgress(0)
            return
        }
        let offsetY  = listScroll.contentView.bounds.origin.y
        let progress = Double(offsetY / scrollable)   // 0=start, 1=end
        sidebarRef?.setScrollProgress(progress)
    }

    // ── navigation ────────────────────────────────────────────────

    private func push(_ s: Screen) {
        selectedIndices.removeAll()
        stack.append(s); render()
    }
    private func replaceTop(_ s: Screen) {
        if stack.isEmpty { stack.append(s) } else { stack[stack.count-1] = s }
        render()
    }
    private func goBack() {
        selectedIndices.removeAll()
        if stack.count > 1 { stack.removeLast(); render() }
    }

    // ── render ────────────────────────────────────────────────────

    override func viewDidHide() {
        super.viewDidHide()
        topBar.closeInlineSearch()
    }
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { topBar.closeInlineSearch() }
    }
    private func render() {
        let isListMode: Bool
        switch currentScreen {
        case .info: isListMode = false
        case .tracks, .localAlbum: isListMode = false
        default: isListMode = true
        }
        if !isHidden {
            onScreenChange?(isListMode)
        }
        
        sidebarRef?.scrollTarget = isListMode ? listScroll : nil
        if isListMode { sidebarRef?.setScrollProgress(0) }
        
        // clear the old rows' font references - prevents a crash
        listView?.subviews.compactMap { $0 as? MusicRowView }.forEach { row in
            row.subviews.compactMap { $0 as? NSTextField }.forEach { label in
                label.font = NSFont.systemFont(ofSize: 12)
                label.stringValue = ""
            }
        }
        listView?.removeFromSuperview()
        
        listScroll.documentView = nil
        listView = nil
        
        let lv = MusicListView(
            width: listScroll.bounds.width > 10 ? listScroll.bounds.width : bounds.width,
            onSelect: { [weak self] idx, cmd, shift in self?.handleSelect(idx, cmd: cmd, shift: shift) }
        )
        listView = lv

        switch currentScreen {

        case .menu:
            topBar.setTitle("· ·"); topBar.showBack(false)
            let libCount = allLibrary.filter { $0.source == "archive" }.count
            lv.section("library")
            if let launchError {
                lv.row(idx: -1, title: launchError, sub: "click to retry") { [weak self] in
                    self?.controller?.start()
                }
            }
            lv.row(idx: 0, title: "jillem full archive",
                   sub: libCount > 0 ? "\(libCount) albums" : (launchError == nil ? "loading..." : "unavailable"),
                   action: libCount > 0 ? { [weak self] in
                       guard let self else { return }
                       if self.allLibrary.isEmpty {
                           self.controller?.refresh()
                       } else {
                           let lib = self.allLibrary.filter { $0.source == "archive" }
                           self.push(.library(lib))
                       }
                   } : nil)
            
            lv.sectionButton("local") { [weak self] in
                self?.addLocalLibrary()
            }
            if localLibraries.isEmpty {
                lv.row(idx: 1, title: "no local folders", sub: "add a folder to get started", action: nil)
            } else {
                for (i, lib) in localLibraries.enumerated() {
                    let path = lib["path"] as? String ?? ""
                    let name = lib["name"] as? String ?? path
                    lv.row(idx: 100 + i, title: name, sub: path) { [weak self] in
                        self?.controller?.localBrowse(path: path)
                    }
                }
            }
            
            lv.section("playlists")
            if playlists.isEmpty {
                lv.row(idx: 2, title: "no playlists yet", sub: "use + to create one", action: nil)
            } else {
                for (i, pl) in playlists.enumerated() {
                    let p = pl
                    lv.row(idx: i + 3, title: pl.name, sub: "\(pl.items.count) albums") { [weak self] in
                        self?.push(.playlist(p))
                    }
                }
            }
            lv.section("queue")
            lv.row(idx: 99, title: "q", sub: "view queue") { [weak self] in self?.showQueue() }

        case .library(let items):
            topBar.setTitle("jillem full archive"); topBar.showBack(true)
            for (i, item) in items.enumerated() {
                let it = item; let sel = selectedIndices.contains(i)
                lv.row(idx: i, title: item.title, sub: nil, selected: sel,
                    action: nil,
                    doubleAction: { [weak self] in self?.controller?.browse(cacheIdx: it.cacheIdx) },
                    onHover: { [weak self] _ in self?.previewCover(for: it) },
                    onHoverEnd: { [weak self] in self?.clearPreviewCover() })
            }

        case .results(let q, let items):
            topBar.setTitle("\"\(q)\" — \(items.count) results"); topBar.showBack(true)
            if items.isEmpty { lv.row(idx: 0, title: "searching...", sub: nil, action: nil) }
            for (i, item) in items.enumerated() {
                let it = item; let sel = selectedIndices.contains(i)
                lv.row(idx: i, title: item.title, sub: item.source, selected: sel,
                    action: nil,
                    doubleAction: { [weak self] in self?.controller?.browse(cacheIdx: it.cacheIdx) },
                    onHover: { [weak self] _ in self?.previewCover(for: it) },
                    onHoverEnd: { [weak self] in self?.clearPreviewCover() })
            }
            
        case .tracks(let albumIdx, let title, _, let items, let source):
            topBar.setTitle(title); topBar.showBack(true)
            if items.isEmpty {
                lv.row(idx: 0, title: "loading tracks...", sub: nil, action: nil)
            } else {
                for item in items {
                    let n = item.n; let ai = albumIdx
                    let numTitle = "\(n + 1).  \(item.title)"
                    let sub = item.duration.isEmpty ? nil : item.duration
                    lv.row(idx: n, title: numTitle, sub: sub,
                           selected: selectedIndices.contains(n),
                           action: nil,
                           doubleAction: { [weak self] in
                               self?.controller?.playTrackWithContext(
                                   cacheIdx: ai, n: n, tracks: items, source: source)
                           })
                }
            }

        case .info(_, let title, let text):
            topBar.setTitle(title); topBar.showBack(true)
            lv.infoText(text)

        case .queue(let items, let cur):
            topBar.setTitle("queue · \(items.count)"); topBar.showBack(true)
            if items.isEmpty {
                lv.row(idx: 0, title: "queue is empty", sub: "use + to add albums", action: nil)
            }
            for (i, item) in items.enumerated() {
                let marker = i == cur ? "> " : "   "
                lv.row(idx: i, title: marker + item.title, sub: item.source, action: nil)
            }

        case .playlist(let pl):
            topBar.setTitle(pl.name); topBar.showBack(true)
            if pl.items.isEmpty {
                lv.row(idx: 0, title: "playlist is empty", sub: nil, action: nil)
            }
            for (i, entry) in pl.items.enumerated() {
                let idx = entry.cacheIdx
                lv.row(idx: i, title: entry.title, sub: entry.source) { [weak self] in
                    self?.controller?.play(cacheIdx: idx)
                }
            }
            lv.section("")
            let plId = pl.id
            lv.row(idx: 99, title: "play all", sub: nil) { [weak self] in
                self?.controller?.playPlaylist(id: plId)
            }
            lv.row(idx: 100, title: "delete", sub: nil) { [weak self] in
                self?.deletePlaylist(pl.id)
            }

        case .localItems(let path, let name, let items):
            topBar.setTitle(name); topBar.showBack(true)
            if items.isEmpty {
                lv.row(idx: 0, title: "empty folder", sub: nil, action: nil)
            }
            for (i, item) in items.enumerated() {
                let type = item["type"] as? String ?? ""
                let itemName = item["name"] as? String ?? ""
                let itemPath = item["path"] as? String ?? ""
                
                if type == "album" {
                    let tracks = item["tracks"] as? [[String: Any]] ?? []
                    lv.row(idx: i, title: itemName, sub: "\(tracks.count) tracks") { [weak self] in
                        self?.push(.localAlbum(itemPath, itemName, tracks, item["cover"] as? String))
                    }
                } else {
                    lv.row(idx: i, title: itemName + "/", sub: nil) { [weak self] in
                        self?.controller?.localBrowse(path: itemPath)
                    }
                }
            }
            lv.section("")
            lv.row(idx: 998, title: "play all", sub: nil) { [weak self] in
                var allTracks: [[String: Any]] = []
                for item in items {
                    if let tracks = item["tracks"] as? [[String: Any]] {
                        allTracks.append(contentsOf: tracks)
                    }
                }
                guard !allTracks.isEmpty else { return }
                if let first = allTracks.first, let firstPath = first["local_path"] as? String {
                    self?.controller?.playLocalWithContext(path: firstPath, tracks: allTracks, trackN: 0)
                }
            }
            lv.row(idx: 999, title: "remove from library", sub: nil) { [weak self] in
                self?.controller?.localRemove(path: path)
                self?.localLibraries.removeAll { ($0["path"] as? String) == path }
                self?.goBack()
            }

        case .localAlbum(let albumPath, let name, let tracks, _):
            topBar.setTitle(name); topBar.showBack(true)
            if tracks.isEmpty {
                lv.row(idx: 0, title: "no tracks", sub: nil, action: nil)
            }
            for (i, t) in tracks.enumerated() {
                let title = t["title"] as? String ?? "Track \(i+1)"
                let numTitle = "\(i + 1).  \(title)"
                let localPath = t["local_path"] as? String ?? ""
                lv.row(idx: i, title: numTitle, sub: nil,
                    selected: selectedIndices.contains(i),
                    action: nil,
                    doubleAction: { [weak self] in
                        self?.controller?.playLocalWithContext(path: localPath, tracks: tracks, trackN: i)
                    })
            }
            lv.section("")
            lv.row(idx: 99, title: "play all", sub: nil) { [weak self] in
                if let first = tracks.first, let firstPath = first["local_path"] as? String {
                    self?.controller?.playLocalWithContext(path: firstPath, tracks: tracks, trackN: 0)
                }
            }
            lv.row(idx: 100, title: "remove from library", sub: nil) { [weak self] in
                self?.controller?.localRemove(path: albumPath)
                self?.goBack()
            }
        }
        lv.finish(scrollView: listScroll)
        lv.refreshFonts()
    }
    
    private func addLocalLibrary() {
        // The music panel belongs to its host, not necessarily the legacy overlay.
        guard let appDelegate = NSApp.delegate as? AppDelegate,
              let ownerWindow = window,
              let contentView = superview else { return }
        
        if contentView.subviews.contains(where: { $0 is FileBrowserPanel }) { return }
        
        // Hide the music panel
        self.isHidden = true
        
        let padL: CGFloat = PhotonFont.chromeValue(40)
        let padR: CGFloat = IconBarFit.panelPadR(padL: 40)
        let padT: CGFloat = PhotonFont.chromeValue(9)
        let base = contentView.bounds
        let frame = CGRect(
            x: base.minX + padL,
            y: base.minY + padT,
            width: base.width - padL - padR,
            height: base.height - padT * 2
        )
        
        let browser = FileBrowserPanel(frame: frame)
        browser.wantsLayer = true
        browser.layer?.backgroundColor = NSColor.clear.cgColor
        browser.autoresizingMask = [.width, .height]
        
        browser.onClose = { [weak self, weak browser] in
            browser?.removeFromSuperview()
            appDelegate.isShowingInputPanel = false
            ownerWindow.ignoresMouseEvents = false
            appDelegate.setEventTapEnabled(true)
            self?.isHidden = false
        }

        browser.onSelect = { [weak self, weak browser] path in
            browser?.onClose?()
            self?.controller?.localAdd(path: path)
        }
        
        browser.onSelectFolder = { [weak self, weak browser] path in
            browser?.onClose?()
            self?.controller?.localAdd(path: path)
        }
        
        contentView.addSubview(browser)
        
        appDelegate.isShowingInputPanel = true
        appDelegate.setEventTapEnabled(false)
        ownerWindow.ignoresMouseEvents = false
        
        browser.loadPath(NSHomeDirectory() + "/Music")
        
        // capture the token and remove it on close - a discarded
        // token leaks one permanent app-wide keyDown listener per open
        var escMonitor: Any?
        escMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak browser] event in
            if event.keyCode == 53, let browser, browser.superview != nil, event.window === browser.window {
                if let editor = browser.window?.firstResponder as? NSTextView, editor.hasMarkedText() { return event }
                if browser.cancelSearchIfNeeded() { return nil }
                browser.onClose?()
                return nil
            }
            return event
        }
        let previousOnClose = browser.onClose
        browser.onClose = {
            if let monitor = escMonitor {
                NSEvent.removeMonitor(monitor)
                escMonitor = nil
            }
            previousOnClose?()
        }
    }
    
    private func previewCover(for item: MusicItem) {
        guard let coverURL = item.cover else { return }
        hoverCoverTimer?.invalidate()
        hoverCoverTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: false) { [weak self] _ in
            self?.onHoverCover?(coverURL)
        }
    }

    private func clearPreviewCover() {
        hoverCoverTimer?.invalidate()
        onHoverCoverEnd?()
    }

    // ── multi-select ──────────────────────────────────────────────

    private func handleSelect(_ idx: Int, cmd: Bool, shift: Bool) {
        if cmd {
            if selectedIndices.contains(idx) { selectedIndices.remove(idx) }
            else { selectedIndices.insert(idx) }
        } else if shift, let last = selectedIndices.max() {
            let lo = min(last, idx); let hi = max(last, idx)
            (lo...hi).forEach { selectedIndices.insert($0) }
        } else {
            if selectedIndices == [idx] { selectedIndices.removeAll() }
            else { selectedIndices = [idx] }
        }
        botBar.setSelectionCount(selectedIndices.count)
        
        // Save the scroll position
        let savedScroll = listScroll.contentView.bounds.origin
        
        render()
        
        // restore the scroll position
        listScroll.contentView.setBoundsOrigin(savedScroll)
    }

    // ── actions ───────────────────────────────────────────────────

    private func playOrPauseSelection() {
        if selectedIndices.isEmpty {
            controller?.pause(); return
        }
        playSelection()
    }

    private func playSelection() {
        let sorted = selectedIndices.sorted()
        switch currentScreen {
        case .tracks(let albumIdx, _, _, let items, let source):
            if let first = sorted.first {
                controller?.playTrackWithContext(
                    cacheIdx: albumIdx, n: first, tracks: items, source: source)
            }
        case .library(let items), .results(_, let items):
            if let first = sorted.first, first < items.count {
                controller?.play(cacheIdx: items[first].cacheIdx)
            }
        default: controller?.pause()
        }
    }

    private func queueSelection() {
        let sorted = selectedIndices.sorted()
        switch currentScreen {
        case .tracks(let albumIdx, _, _, let tracks, _):
            for n in sorted where n < tracks.count {
                controller?.queueTrack(cacheIdx: albumIdx, trackN: n)
            }
        case .library(let items), .results(_, let items):
            for i in sorted where i < items.count {
                controller?.queueAlbum(cacheIdx: items[i].cacheIdx)
            }
        default: break
        }
    }

    private var lastSearchDispatch: String?
    private var lastSearchReplied = false

    private func doSearch(_ q: String) {
        searchQuery = q
        selectedIndices.removeAll()
        let onResultsScreen: Bool = { if case .results = currentScreen { return true }; return false }()
        // Enter re-commits the visible live query: skip the network only when
        // its results already answered; a search that never replied retries.
        guard MusicResultsRouting.shouldDispatch(query: q, lastDispatched: lastSearchDispatch,
                                                 lastReplied: lastSearchReplied, onResultsScreen: onResultsScreen) else { return }
        lastSearchDispatch = q
        lastSearchReplied = false
        if onResultsScreen { replaceTop(.results(q, [])) } else { push(.results(q, [])) }
        controller?.search(q)
    }

    private func showQueue() {
        controller?.queueList()
        push(.queue([], -1))
    }

    private func actionAdd() {
        guard case .tracks(let albumIdx, _, _, _, _) = currentScreen else {
            // outside tracks, still show the menu; just add to queue/playlist
            showAddMenu(cacheIdx: nil)
            return
        }
        showAddMenu(cacheIdx: albumIdx)
    }

    private func showAddMenu(cacheIdx: Int?) {
        subviews.first(where: { $0 is AddMenuView })?.removeFromSuperview()
        
        let menuW: CGFloat = PhotonFont.chromeCharW * 20
        let origin = topBar.addButtonOriginInPanel
        var menuX = origin.x
        if menuX + menuW > bounds.width - 10 { menuX = bounds.width - menuW - 10 }
        
        let menu = AddMenuView(playlists: playlists,
                               frame: CGRect(x: menuX, y: 0, width: menuW, height: 400))
        menu.frame.origin.y = origin.y - menu.totalHeight - 4
        
        menu.alphaValue = 0
        menu.onSelect = { [weak self] action in
            switch action {
            case .queue:
                if let idx = cacheIdx {
                    self?.controller?.queueAlbum(cacheIdx: idx)
                } else {
                    self?.addAllToQueue()
                }
            case .playlist(let id):
                if let idx = cacheIdx {
                    self?.controller?.addToPlaylist(id: id, cacheIdx: idx)
                } else {
                    self?.addAllToPlaylist(id)
                }
            case .newPlaylist:
                self?.actionNewPlaylist()
            case .dismiss:
                break
            }
        }
        menu.onDismiss = { [weak self] in
            self?.subviews.first(where: { $0 is AddMenuView })?.removeFromSuperview()
        }
        addSubview(menu)
        
        // same discarded-token leak as the other monitors - remove on
        // dismiss (dismiss() funnels through onDismiss)
        var escMonitor: Any?
        escMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak menu] event in
            if event.keyCode == 53, event.window === menu?.window {
                menu?.dismiss()
                return nil
            }
            return event
        }
        let previousOnDismiss = menu.onDismiss
        menu.onDismiss = {
            if let escMonitor { NSEvent.removeMonitor(escMonitor) }
            previousOnDismiss?()
        }
        
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.1
            menu.animator().alphaValue = 1
        }
    }
    
    private func addAllToQueue() {
        switch currentScreen {
        case .tracks(let albumIdx, _, _, let tracks, _):
            for t in tracks { controller?.queueTrack(cacheIdx: albumIdx, trackN: t.n) }
        case .library(let items), .results(_, let items):
            for item in items { controller?.queueAlbum(cacheIdx: item.cacheIdx) }
        default: break
        }
    }

    private func addAllToPlaylist(_ plId: String) {
        switch currentScreen {
        case .tracks(let albumIdx, _, _, _, _):
            controller?.addToPlaylist(id: plId, cacheIdx: albumIdx)
        case .library(let items), .results(_, let items):
            for item in items { controller?.addToPlaylist(id: plId, cacheIdx: item.cacheIdx) }
        default: break
        }
    }
    
    private func actionInfo() {
        if case .tracks(let albumIdx, _, _, _, _) = currentScreen {
            controller?.info(cacheIdx: albumIdx)
        }
    }
    
    private func toggleDataMode() {
        guard let mc = controller else { return }
        let newMode = mc.currentDataMode == "" ? "∂" : ""
        mc.currentDataMode = newMode
        mc.setDataMode(newMode)
        botBar.setDataMode(newMode)
    }

    private func actionNewPlaylist() {
        guard let appDelegate = NSApp.delegate as? AppDelegate, !appDelegate.isShowingInputPanel else { return }
        
        guard let parentWin = window else { return }
        
        let pw: CGFloat = 420; let ph: CGFloat = 54
        let parentFrame = parentWin.frame
        let px = parentFrame.midX - pw / 2
        let py = parentFrame.maxY - 100
        
        let panel = GORInputPanel(
            contentRect: CGRect(x: px, y: py, width: pw, height: ph),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered, defer: false)
        panel.isFloatingPanel = true
        panel.becomesKeyOnlyIfNeeded = false
        panel.hidesOnDeactivate = false
        panel.title = ""
        panel.level = .modalPanel
        panel.isMovableByWindowBackground = true
        panel.backgroundColor = NSColor.black
        panel.isOpaque = true
        panel.titlebarAppearsTransparent = true
        panel.appearance = NSAppearance(named: .darkAqua)
        panel.standardWindowButton(.closeButton)?.isHidden = true
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true
        
        let bg = NSView(frame: CGRect(x: 0, y: 0, width: pw, height: ph))
        bg.wantsLayer = true
        bg.layer?.backgroundColor = NSColor.black.cgColor
        
        let tf = NSTextField(frame: CGRect(x: 20, y: 14, width: pw - 40, height: 28))
        tf.font = PhotonFont.chromeNs()
        tf.textColor = .white
        tf.backgroundColor = .clear; tf.drawsBackground = false
        tf.isBordered = false; tf.focusRingType = .none
        tf.isEditable = true
        tf.isSelectable = true
        tf.refusesFirstResponder = false
        tf.placeholderString = "playlist title"
        tf.target = self
        tf.action = #selector(commitPlaylist(_:))
        
        bg.addSubview(tf)
        panel.contentView = bg
        
        // eventTap off
        appDelegate.isShowingInputPanel = true
        appDelegate.setEventTapEnabled(false)
        parentWin.ignoresMouseEvents = true
        
        // re-enable eventTap when the panel closes
        NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: panel, queue: .main
        ) { [weak parentWin] _ in
            appDelegate.isShowingInputPanel = false
            appDelegate.setEventTapEnabled(true)
            parentWin?.ignoresMouseEvents = false
        }
        
        tf.delegate = self
        panel.installStereoIfNeeded(parent: parentWin)
        panel.makeKeyAndOrderFront(nil)
        panel.assertKeyAndFocus(tf)
    }
    
    @objc private func commitPlaylist(_ sender: NSTextField) {
        let name = sender.stringValue.trimmingCharacters(in: .whitespaces)
        sender.window?.close()
        guard !name.isEmpty else { return }
        controller?.newPlaylist(name: name)
    }
    
    private func deletePlaylist(_ plId: String) {
        playlists.removeAll { $0.id == plId }
        controller?.deletePlaylist(id: plId)
        goBack()
    }
}

// ================================================================
//  MusicTopBar - back/title/search bar
// ================================================================

final class MusicTopBar: NSView, NSTextFieldDelegate {

    var onBack:   (() -> Void)?
    var onClose:  (() -> Void)?
    var onSearch: ((String) -> Void)?
    var onLiveSearch: ((String) -> Void)?
    var onAdd:    (() -> Void)?
    var onInfo:   (() -> Void)?
    var onNewPl:  (() -> Void)?
    var onAddLocal: (() -> Void)?
    var addButtonOriginInPanel: CGPoint {
        let frameInTopBar = addBtn.frame
        let pointInPanel = convert(CGPoint(x: frameInTopBar.maxX, y: frameInTopBar.minY), to: superview)
        return pointInPanel
    }

    private let backBtn   = MusicBtn("↰",      hover: "back")
    private let addBtn    = MusicBtn("♥",      hover: "+add")
    private let infoBtn   = MusicBtn("◊",      hover: "info")
    private let plBtn     = MusicBtn("",    hover: "playlist")
    private let closeBtn  = MusicBtn("×",      hover: "close")
    private let searchBtn = MusicBtn("◌", hover: "search")
    private let titleField = NSTextField()

    // Search edits the title in the music panel.
    private var inlineEditing = false
    private var displayedTitle = ""
    private weak var priorResponder: NSResponder?
    // Live search while typing: debounced like the magnet panel, canceled on
    // close, and the last query is prefilled when the search is reopened.
    private var lastQuery = ""
    private var liveRevision = 0
    private var liveWork: DispatchWorkItem?

    override init(frame: NSRect) {
        super.init(frame: frame)
        titleField.addGestureRecognizer(NSClickGestureRecognizer(target: self, action: #selector(titleClicked)))
        wantsLayer = true

        backBtn.expandsLeftToRight = true
        backBtn.tap   = { [weak self] in self?.onBack?() }
        closeBtn.tap  = { [weak self] in self?.onClose?() }
        addBtn.tap    = { [weak self] in self?.onAdd?() }
        infoBtn.tap   = { [weak self] in self?.onInfo?() }
        plBtn.tap     = { [weak self] in self?.onNewPl?() }
        searchBtn.tap = { [weak self] in self?.openSearchPanel() }

        titleField.wantsLayer = true
        titleField.layer?.shadowColor = NSColor.black.cgColor
        titleField.layer?.shadowRadius = PPController.shadowRadius
        titleField.layer?.shadowOpacity = PPController.shadowOpacity
        titleField.layer?.shadowOffset = .zero
        titleField.layer?.masksToBounds = false
        titleField.isBordered = false; titleField.drawsBackground = false
        titleField.isEditable = false; titleField.isSelectable = false
        titleField.font = PhotonFont.chromeNs(); titleField.textColor = .white
        titleField.lineBreakMode = .byTruncatingTail
        titleField.focusRingType = .none; titleField.delegate = self
        titleField.target = self; titleField.action = #selector(commitSearch)
        addSubview(titleField)

        for v in [backBtn, searchBtn, addBtn, infoBtn, plBtn, closeBtn] {
            // Every element is a MusicBtn, and MusicBtn is an NSView: the `as? NSView` could never fail, so it only cost a warning
            // (Swift: "conditional cast from 'MusicBtn' to 'NSView' always succeeds"). Adding them directly says the same thing.
            addSubview(v)
        }
        
        LayoutEngine.shared.addObserver(weakLifetime: self) { [weak self] in
            guard let self else { return }
            self.titleField.font = PhotonFont.chromeNs()
            self.needsLayout = true
        }
        
        VariationBroadcaster.shared.addListener(weakLifetime: self) { [weak self] in
            guard let self, self.window != nil else { return }
            self.titleField.font = PhotonFont.chromeNsDriven(view: self, profile: .title)
        }
    }
    required init?(coder: NSCoder) { fatalError() }

    override var acceptsFirstResponder: Bool { true }

    override func layout() {
        super.layout()
        let h = bounds.height; let pad: CGFloat = 4
        // Back expands left to right from a pinned origin; IconBarFit keeps equal gaps between glyph ink edges, live widths, so a hover title only pushes the slots left of it.
        backBtn.frame = CGRect(x: pad, y: 0, width: backBtn.frame.width, height: h)
        let rightBtns = [closeBtn, plBtn, infoBtn, addBtn, searchBtn] as [MusicBtn]
        let frames = IconBarFit.trailingFrames(right: bounds.width - pad, height: h, gap: IconBarFit.standardGap, buttons: rightBtns.map { IconBarFit.Slot(width: $0.frame.width, ink: $0.inkWidth) })
        for (btn, f) in zip(rightBtns, frames) { btn.frame = f }
        let lineH = PhotonFont.chromeLineH
        titleField.frame = CGRect(x: backBtn.frame.maxX + pad, y: (h - lineH) / 2, width: max(0, (frames.last?.minX ?? (bounds.width - pad)) - backBtn.frame.maxX - pad - pad), height: lineH)
    }

    func setTitle(_ t: String) { displayedTitle = t; if !inlineEditing { titleField.stringValue = t } }
    func showBack(_ b: Bool)   { backBtn.isHidden = !b }

    @objc private func titleClicked() { if !inlineEditing { openSearchPanel() } }
    @objc func openSearchPanel() {
        if inlineEditing { closeInlineSearch(); return }
        guard let host = window, host.canBecomeKey else { return }
        inlineEditing = true; priorResponder = host.firstResponder
        titleField.stringValue = lastQuery
        titleField.isEditable = true; titleField.isSelectable = true
        titleField.placeholderString = "search albums, artists..."
        PanelKeyOwnership.shared.register(ObjectIdentifier(self))
        needsLayout = true; layoutSubtreeIfNeeded()
        host.ignoresMouseEvents = false
        if !NSApp.isActive && !NoActivate.active { NSApp.activate(ignoringOtherApps: true) }
        host.makeKeyAndOrderFront(nil)
        guard host.makeFirstResponder(titleField) else { closeInlineSearch(); return }
        (titleField.currentEditor() as? NSTextView)?.selectAll(nil)
    }
    @discardableResult func closeInlineSearch() -> Bool {
        guard inlineEditing else { return false }
        cancelLiveSearch()
        inlineEditing = false
        let host = window
        if titleField.currentEditor() != nil { _ = host?.makeFirstResponder(nil) }
        titleField.isEditable = false; titleField.isSelectable = false
        titleField.placeholderString = nil; titleField.stringValue = displayedTitle
        PanelKeyOwnership.shared.unregister(ObjectIdentifier(self))
        if let view = priorResponder as? NSView, view.window === host { _ = host?.makeFirstResponder(view) }
        priorResponder = nil; needsLayout = true
        return true
    }
    private func cancelLiveSearch() {
        liveRevision &+= 1
        liveWork?.cancel(); liveWork = nil
    }
    func controlTextDidChange(_ notification: Notification) {
        guard inlineEditing, let field = notification.object as? NSTextField,
              field === titleField else { return }
        cancelLiveSearch()
        if let editor = field.currentEditor() as? NSTextView, editor.hasMarkedText() { return }
        let query = field.stringValue.trimmingCharacters(in: .whitespaces)
        // An emptied field keeps the current screen; Esc or an empty Enter is the way out.
        guard !query.isEmpty else { return }
        let revision = liveRevision
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.inlineEditing, self.liveRevision == revision,
                  self.titleField.stringValue.trimmingCharacters(in: .whitespaces) == query else { return }
            self.liveWork = nil
            self.lastQuery = query
            self.onLiveSearch?(query)
        }
        liveWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: work)
    }
    @objc private func commitSearch() {
        guard inlineEditing else { return }
        let q = titleField.stringValue.trimmingCharacters(in: .whitespaces)
        closeInlineSearch()
        guard !q.isEmpty else { return }
        lastQuery = q
        setTitle("\"\(q)\"")
        onSearch?(q)
    }
    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        guard inlineEditing, control === titleField, !textView.hasMarkedText() else { return false }
        if selector == #selector(NSResponder.cancelOperation(_:)) { closeInlineSearch(); return true }
        if selector == #selector(NSResponder.insertNewline(_:)) { commitSearch(); return true }
        return false
    }
    deinit { PanelKeyOwnership.shared.unregister(ObjectIdentifier(self)) }

    override func viewDidHide() {
        super.viewDidHide()
        closeInlineSearch()
    }
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { closeInlineSearch() }
    }
    override func mouseMoved(with e: NSEvent) {
        if let winPt = window?.contentView?.convert(e.locationInWindow, from: nil) {
            VariationBroadcaster.shared.update(windowPt: winPt)
        }
    }
}

// ================================================================
//  MusicBotBar - now-playing bar
// ================================================================

final class MusicBotBar: NSView {

    var onPrev:     (() -> Void)?
    var onPlayPause:(() -> Void)?
    var onNext:     (() -> Void)?
    var onQueue:    (() -> Void)?
    var onQueueSel: (() -> Void)?
    var onDataMode: (() -> Void)?

    private let prevBtn  = MusicBtn("←",  hover: "prev")
    private let playBtn  = MusicBtn("∆",  hover: "play")
    private let nextBtn  = MusicBtn("→",  hover: "next")
    private let qBtn     = MusicBtn("",  hover: "queue")
    private let dataModeBtn = MusicBtn("", hover: "wi-fi mode")
    private let titleLayer = CATextLayer()

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true

        prevBtn.tap  = { [weak self] in self?.onPrev?() }
        playBtn.tap  = { [weak self] in self?.onPlayPause?() }
        nextBtn.tap  = { [weak self] in self?.onNext?() }
        qBtn.tap     = { [weak self] in self?.onQueue?() }
        dataModeBtn.tap = { [weak self] in self?.onDataMode?() }

        titleLayer.contentsScale = NSScreen.main?.backingScaleFactor ?? 2
        titleLayer.isWrapped = false
        titleLayer.truncationMode = .end
        titleLayer.foregroundColor = NSColor.white.withAlphaComponent(1.0).cgColor
        titleLayer.font = PhotonFont.chromeCt()
        if titleLayer.fontSize != PhotonFont.chromeSize { titleLayer.fontSize = PhotonFont.chromeSize }
        titleLayer.string = " …"
        titleLayer.shadowColor = NSColor.black.cgColor
        titleLayer.shadowRadius = PPController.shadowRadius
        titleLayer.shadowOpacity = PPController.shadowOpacity
        titleLayer.shadowOffset = .zero
        layer?.addSublayer(titleLayer)

        for v in [prevBtn, playBtn, nextBtn, titleLayer, dataModeBtn, qBtn] {
            if let btn = v as? NSView { addSubview(btn) }
        }
        
        LayoutEngine.shared.addObserver(weakLifetime: self) { [weak self] in
            guard let self else { return }
            self.titleLayer.font = PhotonFont.chromeCt()
            if self.titleLayer.fontSize != PhotonFont.chromeSize { self.titleLayer.fontSize = PhotonFont.chromeSize }
            self.needsLayout = true
        }
        
        VariationBroadcaster.shared.addListener(weakLifetime: self) { [weak self] in
            guard let self, self.window != nil else { return }
            let newFont = PhotonFont.chromeCtDriven(view: self, profile: .title)
            PhotonFont.setIfChanged(newFont, on: self.titleLayer)
        }
    }
    required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        let h = bounds.height; let pad: CGFloat = 4
        let lineH = PhotonFont.chromeLineH
        
        prevBtn.frame = CGRect(x: pad, y: 0, width: prevBtn.frame.width, height: h)
        playBtn.frame = CGRect(x: prevBtn.frame.maxX + pad, y: 0, width: playBtn.frame.width, height: h)
        nextBtn.frame = CGRect(x: playBtn.frame.maxX + pad, y: 0, width: nextBtn.frame.width, height: h)
        
        qBtn.frame = CGRect(x: bounds.width - qBtn.frame.width - pad, y: 0, width: qBtn.frame.width, height: h)
        dataModeBtn.frame = CGRect(x: qBtn.frame.minX - dataModeBtn.frame.width - pad, y: 0, width: dataModeBtn.frame.width, height: h)
        
        let tx = nextBtn.frame.maxX + pad
        titleLayer.frame = CGRect(x: tx, y: (h - lineH) / 2,
                                   width: dataModeBtn.frame.minX - tx - pad, height: lineH)
    }

    func setTitle(_ t: String)     { titleLayer.string = t.isEmpty ? "—" : t }
    func setPlaying(_ p: Bool)     { playBtn.setShortLabel(p ? "∆" : "∆", hover: p ? "pause" : "play") }
    func setQueueCount(_ n: Int)   { qBtn.setShortLabel(n > 0 ? "q\(n)" : "q", hover: "queue · \(n)") }
    func setSelectionCount(_ n: Int) {
        playBtn.setShortLabel("∆", hover: n > 0 ? "play \(n) selected" : "play")
    }
    func setDataMode(_ mode: String) {
        dataModeBtn.setShortLabel(mode, hover: mode == "" ? "wi-fi mode" : "data mode")
    }
    override func mouseMoved(with e: NSEvent) {
        if let winPt = window?.contentView?.convert(e.locationInWindow, from: nil) {
            VariationBroadcaster.shared.update(windowPt: winPt)
        }
    }
}

// ================================================================
//  MusicListView - scroll content, row pool
// ================================================================

final class MusicListView: NSView {

    private let rowH: CGFloat = PhotonFont.chromeLineH
    private let secH: CGFloat = PhotonFont.chromeLineH
    private var nextY: CGFloat = 0
    private var onSelect: ((Int, Bool, Bool) -> Void)?
    private var addedLayers: [CALayer] = []
    
    // Virtual scrolling
    private struct RowDef {
        let idx: Int
        let title: String
        let sub: String?
        var selected: Bool
        let action: (() -> Void)?
        let doubleAction: (() -> Void)?
        let onHover: ((Int) -> Void)?
        let onHoverEnd: (() -> Void)?
        let y: CGFloat
    }
    private var rowDefs: [RowDef] = []
    private var rowPool: [MusicRowView] = []
    private var visibleStart: Int = 0
    private var visibleEnd: Int = 0
    private var lastKnownOffset: CGFloat = 0
    private weak var scrollView: NSScrollView?

    init(width: CGFloat, onSelect: ((Int, Bool, Bool) -> Void)?) {
        self.onSelect = onSelect
        super.init(frame: CGRect(x: 0, y: 0, width: max(width, 100), height: 800))
        wantsLayer = true
    }
    required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    func section(_ title: String) {
        let layer = CATextLayer()
        layer.contentsScale = NSScreen.main?.backingScaleFactor ?? 2
        layer.isWrapped = false
        layer.foregroundColor = NSColor.white.withAlphaComponent(0.5).cgColor
        layer.font = PhotonFont.chromeCt()
        if layer.fontSize != PhotonFont.chromeSize { layer.fontSize = PhotonFont.chromeSize }
        layer.string = title.uppercased()
        layer.shadowColor = NSColor.black.cgColor
        layer.shadowRadius = PPController.shadowRadius
        layer.shadowOpacity = PPController.shadowOpacity
        layer.shadowOffset = .zero
        self.layer?.addSublayer(layer)
        addedLayers.append(layer)
        layer.frame = CGRect(x: 12, y: nextY, width: bounds.width - 24, height: secH)
        nextY += secH + 2
    }

    func sectionButton(_ title: String, action: @escaping () -> Void) {
        let btn = MusicSectionButton(title: title, action: action)
        addSubview(btn)
        btn.frame = CGRect(x: 0, y: nextY, width: bounds.width, height: secH)
        nextY += secH + 2
    }

    func row(idx: Int, title: String, sub: String?, selected: Bool = false,
             action: (() -> Void)?, doubleAction: (() -> Void)? = nil,
             onHover: ((Int) -> Void)? = nil, onHoverEnd: (() -> Void)? = nil) {
        rowDefs.append(RowDef(idx: idx, title: title, sub: sub, selected: selected,
                              action: action, doubleAction: doubleAction,
                              onHover: onHover, onHoverEnd: onHoverEnd,
                              y: nextY))
        nextY += rowH + 1
    }

    func infoText(_ text: String) {
        let layer = CATextLayer()
        layer.contentsScale = NSScreen.main?.backingScaleFactor ?? 2
        layer.isWrapped = true
        layer.foregroundColor = NSColor.white.withAlphaComponent(1.0).cgColor
        layer.font = PhotonFont.chromeCt()
        if layer.fontSize != PhotonFont.chromeSize { layer.fontSize = PhotonFont.chromeSize }
        layer.string = text
        layer.shadowColor = NSColor.black.cgColor
        layer.shadowRadius = PPController.shadowRadius
        layer.shadowOpacity = PPController.shadowOpacity
        layer.shadowOffset = .zero
        let w = bounds.width - 24
        let nsFont = PhotonFont.chromeNs()
        let rect = (text as NSString).boundingRect(
            with: CGSize(width: w, height: 9999),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: nsFont]
        )
        let h = rect.height + 16
        self.layer?.addSublayer(layer)
        addedLayers.append(layer)
        layer.frame = CGRect(x: 12, y: nextY, width: w, height: h)
        nextY += h + 8
    }

    func refreshFonts() {
        addedLayers.forEach { layer in
            if let textLayer = layer as? CATextLayer {
                textLayer.font = PhotonFont.chromeCt()
                if textLayer.fontSize != PhotonFont.chromeSize { textLayer.fontSize = PhotonFont.chromeSize }
            }
        }
        // update the pooled rows too
        rowPool.forEach { $0.needsLayout = true }
    }

    func finish(scrollView: NSScrollView) {
        self.scrollView = scrollView
        let totalH = max(nextY + 8, scrollView.bounds.height + 1)
        frame = CGRect(x: 0, y: 0, width: bounds.width, height: totalH)
        scrollView.documentView = self
        
        // Scroll observer
        NotificationCenter.default.removeObserver(self, name: NSView.boundsDidChangeNotification, object: scrollView.contentView)
        NotificationCenter.default.addObserver(
            self, selector: #selector(scrollChanged),
            name: NSView.boundsDidChangeNotification,
            object: scrollView.contentView
        )
        
        layoutVisibleRows()
    }
    
    func clearLayers() {
        addedLayers.forEach { $0.removeFromSuperlayer() }
        addedLayers.removeAll()
    }

    // MARK: - Virtual Scrolling
    
    override func layout() {
        super.layout()
        if scrollView != nil { layoutVisibleRows() }
    }
    
    @objc private func scrollChanged() {
        guard let sv = scrollView else { return }
        let offset = sv.contentView.bounds.origin.y
        guard abs(offset - lastKnownOffset) > rowH else { return }
        lastKnownOffset = offset
        layoutVisibleRows()
    }
    
    private var visibleRowViews: [Int: MusicRowView] = [:]
    private func layoutVisibleRows() {
        guard let sv = scrollView, !rowDefs.isEmpty else { return }
        
        let visibleRect = sv.contentView.bounds
        let buffer = 3
        let start = max(0, Int(visibleRect.minY / (rowH + 1)) - buffer)
        let end = min(rowDefs.count, Int(visibleRect.maxY / (rowH + 1)) + buffer + 1)
        
        guard start != visibleStart || end != visibleEnd else { return }
        
        // Preserve overlap; only rows leaving the viewport return to the pool.
        for index in Array(visibleRowViews.keys) where index < start || index >= end {
            if let row = visibleRowViews.removeValue(forKey: index) {
                row.removeFromSuperview()
                rowPool.append(row)
            }
        }

        // Create/pool rows
        for i in start..<end where visibleRowViews[i] == nil {
            let d = rowDefs[i]
            let y = d.y
            
            let row: MusicRowView
            if let pooled = rowPool.popLast() {
                row = pooled
                row.reconfigure(
                    idx: d.idx, title: d.title, sub: d.sub, selected: d.selected,
                    action: d.action, doubleAction: d.doubleAction,
                    onSelect: onSelect,
                    onHover: d.onHover, onHoverEnd: d.onHoverEnd
                )
            } else {
                row = MusicRowView(
                    idx: d.idx, title: d.title, sub: d.sub, height: rowH,
                    selected: d.selected, action: d.action, doubleAction: d.doubleAction,
                    onSelect: onSelect,
                    onHover: d.onHover, onHoverEnd: d.onHoverEnd
                )
            }
            row.frame = CGRect(x: 0, y: y, width: bounds.width, height: rowH)
            addSubview(row)
            visibleRowViews[i] = row
        }
        
        visibleStart = start
        visibleEnd = end
    }
}

final class MusicSectionButton: NSView {
    private let titleLayer = CATextLayer()
    private let action: () -> Void
    
    init(title: String, action: @escaping () -> Void) {
        self.action = action
        super.init(frame: .zero)
        wantsLayer = true
        
        titleLayer.contentsScale = NSScreen.main?.backingScaleFactor ?? 2
        titleLayer.isWrapped = false
        titleLayer.foregroundColor = NSColor.white.withAlphaComponent(0.5).cgColor
        titleLayer.font = PhotonFont.chromeCt()
        if titleLayer.fontSize != PhotonFont.chromeSize { titleLayer.fontSize = PhotonFont.chromeSize }
        titleLayer.string = title.uppercased()
        layer?.addSublayer(titleLayer)
        
        addTrackingArea(NSTrackingArea(rect: .zero,
            options: [.activeAlways, .mouseEnteredAndExited, .inVisibleRect],
            owner: self, userInfo: nil))
    }
    required init?(coder: NSCoder) { fatalError() }
    
    override func layout() {
        super.layout()
        titleLayer.frame = CGRect(x: 12, y: 0, width: bounds.width - 24, height: bounds.height)
    }
    
    override func mouseEntered(with e: NSEvent) {
        titleLayer.foregroundColor = NSColor.white.withAlphaComponent(0.6).cgColor
    }
    override func mouseExited(with e: NSEvent) {
        titleLayer.foregroundColor = NSColor.white.withAlphaComponent(0.28).cgColor
    }
    override func mouseUp(with e: NSEvent) {
        action()
    }
}

// ================================================================
//  MusicRowView - single list row
// ================================================================

final class MusicRowView: NSView {

    private var action: (() -> Void)?
    private var doubleAction: (() -> Void)?
    private var onSelect: ((Int, Bool, Bool) -> Void)?
    var rowIdx: Int
    private var hovered = false
    private var selected: Bool
    
    private var onHover: ((Int) -> Void)?
    private var onHoverEnd: (() -> Void)?

    private let titleLayer = CATextLayer()
    private let subLayer = CATextLayer()
    private var hasSub = false
    private var variationToken: UUID?

    init(idx: Int, title: String, sub: String?, height: CGFloat,
         selected: Bool, action: (() -> Void)?, doubleAction: (() -> Void)? = nil,
         onSelect: ((Int, Bool, Bool) -> Void)?,
         onHover: ((Int) -> Void)? = nil, onHoverEnd: (() -> Void)? = nil) {
        self.rowIdx = idx
        self.action = action
        self.doubleAction = doubleAction
        self.onSelect = onSelect
        self.onHover = onHover
        self.onHoverEnd = onHoverEnd
        self.selected = selected
        super.init(frame: .zero)
        wantsLayer = true

        // Title layer
        titleLayer.contentsScale = NSScreen.main?.backingScaleFactor ?? 2
        titleLayer.isWrapped = false
        titleLayer.truncationMode = .end
        titleLayer.foregroundColor = NSColor.white.cgColor
        titleLayer.font = selected ? PhotonFont.chromeCt(wght: 700) : PhotonFont.chromeCt()
        if titleLayer.fontSize != PhotonFont.chromeSize { titleLayer.fontSize = PhotonFont.chromeSize }
        titleLayer.string = title
        titleLayer.shadowColor = NSColor.black.cgColor
        titleLayer.shadowRadius = PPController.shadowRadius
        titleLayer.shadowOpacity = PPController.shadowOpacity
        titleLayer.shadowOffset = .zero
        layer?.addSublayer(titleLayer)

        // Sub layer
        if let sub, !sub.isEmpty {
            hasSub = true
            subLayer.contentsScale = NSScreen.main?.backingScaleFactor ?? 2
            subLayer.isWrapped = false
            subLayer.truncationMode = .end
            subLayer.foregroundColor = NSColor.white.withAlphaComponent(0.4).cgColor
            subLayer.font = PhotonFont.chromeCt()
            if subLayer.fontSize != PhotonFont.chromeSize { subLayer.fontSize = PhotonFont.chromeSize }
            subLayer.string = sub
            subLayer.alignmentMode = .right
            subLayer.shadowColor = NSColor.black.cgColor
            subLayer.shadowRadius = PPController.shadowRadius
            subLayer.shadowOpacity = PPController.shadowOpacity
            subLayer.shadowOffset = .zero
            layer?.addSublayer(subLayer)
        }

        if action != nil || doubleAction != nil || onSelect != nil || onHover != nil {
            addTrackingArea(NSTrackingArea(rect: .zero,
                options: [.activeAlways, .mouseEnteredAndExited, .mouseMoved, .inVisibleRect],
                owner: self, userInfo: nil))
        }
        
        LayoutEngine.shared.addObserver(weakLifetime: self) { [weak self] in
            self?.needsLayout = true
            DispatchQueue.main.async { self?.updateFontVariation() }
        }
        
        // single listener - tracked by token, removed in deinit
        variationToken = VariationBroadcaster.shared.addListener { [weak self] in
            DispatchQueue.main.async { self?.updateFontVariation() }
        }
    }
    required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        let h = bounds.height; let pad: CGFloat = 12
        let subW: CGFloat = hasSub ? 190 : 0
        
        titleLayer.frame = CGRect(x: pad, y: (h - PhotonFont.chromeLineH) / 2,
                                   width: bounds.width - subW - pad*2 - 4,
                                   height: PhotonFont.chromeLineH)
        if hasSub {
            subLayer.frame = CGRect(x: bounds.width - subW - pad, y: (h - PhotonFont.chromeLineH) / 2,
                                     width: subW, height: PhotonFont.chromeLineH)
        }
    }

    override func mouseEntered(with e: NSEvent) {
        hovered = true
        updateFontVariation()
        onHover?(rowIdx)
    }
    
    override func mouseMoved(with e: NSEvent) {
        if let winPt = window?.contentView?.convert(e.locationInWindow, from: nil) {
            VariationBroadcaster.shared.update(windowPt: winPt)
        }
        updateFontVariation()
    }

    override func mouseExited(with e: NSEvent) {
        hovered = false
        updateFontVariation()
        onHoverEnd?()
    }
    
    func reconfigure(idx: Int, title: String, sub: String?, selected: Bool,
                     action: (() -> Void)?, doubleAction: (() -> Void)? = nil,
                     onSelect: ((Int, Bool, Bool) -> Void)?,
                     onHover: ((Int) -> Void)? = nil, onHoverEnd: (() -> Void)? = nil) {
        self.rowIdx = idx
        self.selected = selected
        self.action = action
        self.doubleAction = doubleAction
        self.onSelect = onSelect
        self.onHover = onHover
        self.onHoverEnd = onHoverEnd
        
        titleLayer.string = title
        titleLayer.font = selected ? PhotonFont.chromeCt(wght: 700) : PhotonFont.chromeCt()
        titleLayer.foregroundColor = NSColor.white.cgColor
        
        if let sub, !sub.isEmpty {
            hasSub = true
            subLayer.string = sub
            subLayer.isHidden = false
        } else {
            hasSub = false
            subLayer.isHidden = true
        }
        
        updateFontVariation()
    }
    
    private func updateFontVariation() {
        guard isEffectivelyVisible else { return }; if selected {
            PhotonFont.setIfChanged(PhotonFont.chromeCt(wght: 700), on: titleLayer)
            titleLayer.setForegroundIfChanged(NSColor.white.cgColor)
            return
        }
        
        let p = verticalProximity(to: self, radius: 180)
        
        if p <= 0 && !hovered {
            PhotonFont.setIfChanged(PhotonFont.chromeCt(wght: 200, SIZE: PhotonFont.chromeSize * 0.85), on: titleLayer)
            titleLayer.setForegroundIfChanged((ScreenCaptureEngine.shared.currentColor(for: "subtitle") ?? .white).withAlphaComponent(0.45).cgColor)
            return
        }
        
        let curv = VariationBroadcaster.shared.curve(p, power: 2.0)
        let alpha: CGFloat = 0.45 + 0.55 * CGFloat(curv)
        
        let newFont = PhotonFont.chromeCtDriven(view: self, profile: .row)
        PhotonFont.setIfChanged(newFont, on: titleLayer)
        titleLayer.setForegroundIfChanged((ScreenCaptureEngine.shared.currentColor(for: "subtitle") ?? .white).withAlphaComponent(alpha).cgColor)
    }

    private func verticalProximity(to view: NSView, radius: CGFloat) -> CGFloat {
        guard let win = view.window else { return 0 }
        let center = view.convert(NSPoint(x: 0, y: view.bounds.midY), to: win.contentView)
        let dy = abs(VariationBroadcaster.shared.mouseWindowPt.y - center.y)
        return max(0, min(1, 1.0 - dy / radius))
    }

    override func mouseDown(with e: NSEvent) {
        titleLayer.font = PhotonFont.chromeCt(wght: 700)
    }
    override func mouseUp(with e: NSEvent) {
        let cmd   = e.modifierFlags.contains(.command)
        let shift = e.modifierFlags.contains(.shift)
        titleLayer.font = selected ? PhotonFont.chromeCt(wght: 700) : PhotonFont.chromeCt()
        if cmd || shift {
            onSelect?(rowIdx, cmd, shift)
        } else if e.clickCount == 2 {
            doubleAction?()
        } else {
           onSelect?(rowIdx, false, false)
           action?()
       }
    }
    
    deinit {
        if let token = variationToken {
            VariationBroadcaster.shared.removeListener(token)
        }
    }
}

// ================================================================
//  MusicBtn - label + hover tooltip expansion via variable font
// ================================================================

final class MusicBtn: NSView {
    var tap: (() -> Void)?

    private let textLayer = CATextLayer()
    private var shortLabel: String
    private var hoverLabel: String
    private var isHovered = false
    private var typeTimer: Timer?
    private var fadeTimer: Timer?

    /// WHY: back-style buttons expand the hover title left to right with the origin pinned, so the glyph never shifts.
    var expandsLeftToRight = false { didSet { textLayer.alignmentMode = expandsLeftToRight ? .left : .right } }

    init(_ short: String, hover: String) {
        self.shortLabel = short
        self.hoverLabel = hover
        super.init(frame: CGRect(x: 0, y: 0, width: PhotonFont.chromeValue(32), height: PhotonFont.chromeLineH))
        wantsLayer = true
        
        textLayer.contentsScale = NSScreen.main?.backingScaleFactor ?? 2
        textLayer.isWrapped = false
        textLayer.foregroundColor = NSColor.white.withAlphaComponent(1.0).cgColor
        textLayer.font = PhotonFont.chromeCt()
        if textLayer.fontSize != PhotonFont.chromeSize { textLayer.fontSize = PhotonFont.chromeSize }
        textLayer.alignmentMode = .right
        textLayer.string = short
        textLayer.shadowColor = NSColor.black.cgColor
        textLayer.shadowRadius = PPController.shadowRadius
        textLayer.shadowOpacity = PPController.shadowOpacity
        textLayer.shadowOffset = .zero
        
        layer?.addSublayer(textLayer)
        addTrackingArea(NSTrackingArea(rect: .zero,
            options: [.activeAlways, .mouseEnteredAndExited, .inVisibleRect],
            owner: self, userInfo: nil))
        
        LayoutEngine.shared.addObserver(weakLifetime: self) { [weak self] in
            guard let self else { return }
            self.textLayer.font = PhotonFont.chromeCt()
            if self.textLayer.fontSize != PhotonFont.chromeSize { self.textLayer.fontSize = PhotonFont.chromeSize }
            self.needsLayout = true; self.superview?.needsLayout = true
        }
        
        VariationBroadcaster.shared.addListener(weakLifetime: self) { [weak self] in
            guard let self, self.window != nil else { return }
            if !self.isHovered {
                // WHY: the driven face changes glyph widths with proximity; on a width change the bar must re-lay or ink overlaps.
                // An unchanged driven font keeps the ink width, so the steady path skips both CTLine measures;
                // setIfChanged still runs on every fanout, keeping its change telemetry exact.
                let newFont = PhotonFont.chromeCtDriven(view: self, profile: .button)
                if self.textLayer.font.map({ CFEqual($0, newFont) }) ?? false {
                    PhotonFont.setIfChanged(newFont, on: self.textLayer)
                } else {
                    let widthBefore = self.inkWidth
                    PhotonFont.setIfChanged(newFont, on: self.textLayer)
                    if self.inkWidth != widthBefore { self.superview?.needsLayout = true }
                }
            }
        }
    }
    required init?(coder: NSCoder) { fatalError() }

    /// WHY: gaps must measure the font the layer renders (driven face swaps with proximity), not a parallel NSFont guess.
    private func measureInk(_ s: String) -> CGFloat {
        guard !s.isEmpty, let rawFont = textLayer.font else { return 0 }
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: rawFont as! CTFont]))
        return max(CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil)), CTLineGetBoundsWithOptions(line, [.useGlyphPathBounds]).maxX)
    }
    var inkWidth: CGFloat { measureInk((textLayer.string as? String) ?? shortLabel) }

    func setLabel(_ s: String)  { shortLabel = s; if !isHovered { textLayer.string = s } }
    func setShortLabel(_ s: String, hover h: String) {
        shortLabel = s; hoverLabel = h
        if !isHovered { textLayer.string = s }
    }

    override func layout() {
        super.layout()
        textLayer.frame = bounds
    }

    /// When a container owns hover for its buttons (IPTVTopBar), the button's own tracking events
    /// are ignored so exactly one owner calls beginHover/endHover and they cannot fight.
    var externalHover = false
    override func mouseEntered(with e: NSEvent) { if !externalHover { beginHover() } }

    // Hover entry points are separate from NSEvent so a container can drive them from its own
    // mouse-moved tracking when a button's own tracking area does not deliver (IPTVTopBar).
    func beginHover() {
        if isHovered { return }
        isHovered = true
        fadeTimer?.invalidate()
        textLayer.foregroundColor = NSColor.white.cgColor
        
        typeTimer?.invalidate()
        let chars = Array(hoverLabel)
        var idx = 0
        typeTimer = Timer.scheduledTimer(withTimeInterval: 0.04, repeats: true) { [weak self] t in
            guard let self else { t.invalidate(); return }
            idx += 1
            let partial = String(chars.prefix(idx))
            self.textLayer.string = partial
            
            self.frame = IconBarFit.hoverFrame(current: self.frame, ink: self.measureInk(partial), minWidth: PhotonFont.chromeValue(32), textPad: PhotonFont.chromeValue(8), expandsLeftToRight: self.expandsLeftToRight)
            self.superview?.needsLayout = true
            
            if idx >= chars.count {
                t.invalidate()
                self.typeTimer = nil
            }
        }
    }

    override func mouseExited(with e: NSEvent) { if !externalHover { endHover() } }

    func endHover() {
        if !isHovered { return }
        isHovered = false
        typeTimer?.invalidate()
        
        let currentText = textLayer.string as? String ?? ""
        let chars = Array(currentText)
        guard !chars.isEmpty else { return }
        
        var idx = chars.count
        fadeTimer = Timer.scheduledTimer(withTimeInterval: 0.02, repeats: true) { [weak self] t in
            guard let self else { t.invalidate(); return }
            idx -= 1
            if idx <= 0 {
                self.textLayer.string = self.shortLabel
                self.textLayer.foregroundColor = NSColor.white.withAlphaComponent(1.0).cgColor
                self.textLayer.font = PhotonFont.chromeCt()
                self.frame = IconBarFit.hoverFrame(current: self.frame, ink: 0, minWidth: PhotonFont.chromeValue(32), textPad: 0, expandsLeftToRight: self.expandsLeftToRight)
                self.superview?.needsLayout = true
                t.invalidate()
                self.fadeTimer = nil
            } else {
                let partial = String(chars.prefix(idx))
                self.textLayer.string = partial
                self.frame = IconBarFit.hoverFrame(current: self.frame, ink: self.measureInk(partial), minWidth: PhotonFont.chromeValue(32), textPad: PhotonFont.chromeValue(8), expandsLeftToRight: self.expandsLeftToRight)
                self.superview?.needsLayout = true
            }
        }
    }
    
    override func mouseDown(with e: NSEvent) {
        textLayer.foregroundColor = NSColor.white.withAlphaComponent(0.7).cgColor
    }
    override func mouseUp(with e: NSEvent) {
        textLayer.foregroundColor = NSColor.white.cgColor
        tap?()
    }
}

//  +AddMenuView

final class AddMenuView: NSView {
    var onSelect: ((AddMenuAction) -> Void)?
    var onDismiss: (() -> Void)?
    var totalHeight: CGFloat { frame.height }
    enum AddMenuAction {
        case queue
        case playlist(String)
        case newPlaylist
        case dismiss
    }
    
    private let playlists: [Playlist]
    private var rows: [AddMenuRow] = []
    private var selectedIndex: Int = -1
    private let rowH: CGFloat = PhotonFont.chromeLineH + 2
    
    init(playlists: [Playlist], frame: CGRect) {
        self.playlists = playlists
        super.init(frame: frame)
        wantsLayer = true
        build()
    }
    required init?(coder: NSCoder) { fatalError() }
    
    private func build() {
        var y: CGFloat = 0
        
        // Close
        let closeRow = AddMenuRow(title: "close", indent: 0, action: .dismiss)
        closeRow.frame = CGRect(x: 0, y: y, width: bounds.width, height: rowH)
        closeRow.onTap = { [weak self] in self?.dismiss() }
        addSubview(closeRow)
        rows.append(closeRow)
        y += rowH
        
        // Add to Queue
        let qRow = AddMenuRow(title: "queue", indent: 0, action: .queue)
        qRow.frame = CGRect(x: 0, y: y, width: bounds.width, height: rowH)
        qRow.onTap = { [weak self] in self?.select(.queue) }
        addSubview(qRow)
        rows.append(qRow)
        y += rowH
        
        // Playlists
        if !playlists.isEmpty {
            for pl in playlists {
                let plRow = AddMenuRow(title: pl.name, indent: 2, action: .playlist(pl.id))
                plRow.frame = CGRect(x: 0, y: y, width: bounds.width, height: rowH)
                plRow.onTap = { [weak self] in self?.select(.playlist(pl.id)) }
                addSubview(plRow)
                rows.append(plRow)
                y += rowH
            }
        }
        
        // New playlist
        let newRow = AddMenuRow(title: "new playlist...", indent: 0, action: .newPlaylist)
        newRow.frame = CGRect(x: 0, y: y, width: bounds.width, height: rowH)
        newRow.onTap = { [weak self] in self?.select(.newPlaylist) }
        addSubview(newRow)
        rows.append(newRow)
        y += rowH
        
        frame.size.height = y
        
        addTrackingArea(NSTrackingArea(rect: bounds,
            options: [.activeAlways, .mouseMoved, .mouseEnteredAndExited, .inVisibleRect],
            owner: self, userInfo: nil))
    }
    
    private func select(_ action: AddMenuAction) {
        onSelect?(action)
        dismiss()
    }
    
    func dismiss() {
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.12
            animator().alphaValue = 0
        }) { [weak self] in
            self?.onDismiss?()
            self?.removeFromSuperview()
        }
    }
    
    override func mouseMoved(with e: NSEvent) {
        let pt = convert(e.locationInWindow, from: nil)
        for (i, row) in rows.enumerated() {
            if row.frame.contains(pt) && row.isSelectable {
                selectedIndex = i
                row.highlight()
            } else {
                row.unhighlight()
            }
        }
    }
    
    override func mouseUp(with e: NSEvent) {
        if bounds.contains(convert(e.locationInWindow, from: nil)) { return }
        dismiss()
    }
}

// Add menu row
final class AddMenuRow: NSView {
    var onTap: (() -> Void)?
    var isSelectable = true
    
    private let titleLayer = CATextLayer()
    private let action: AddMenuView.AddMenuAction?
    private let indent: Int
    
    init(title: String, indent: Int, action: AddMenuView.AddMenuAction?) {
        self.indent = indent
        self.action = action
        super.init(frame: .zero)
        wantsLayer = true
        
        titleLayer.contentsScale = NSScreen.main?.backingScaleFactor ?? 2
        titleLayer.isWrapped = false
        titleLayer.foregroundColor = NSColor.white.withAlphaComponent(0.7).cgColor
        titleLayer.font = PhotonFont.chromeCt()
        if titleLayer.fontSize != PhotonFont.chromeSize { titleLayer.fontSize = PhotonFont.chromeSize }
        titleLayer.string = String(repeating: "  ", count: indent) + title
        titleLayer.alignmentMode = .right
        titleLayer.shadowColor = NSColor.black.cgColor
        titleLayer.shadowRadius = PPController.shadowRadius
        titleLayer.shadowOpacity = PPController.shadowOpacity
        titleLayer.shadowOffset = .zero
        layer?.addSublayer(titleLayer)
    }
    required init?(coder: NSCoder) { fatalError() }
    
    override func layout() {
        super.layout()
        titleLayer.frame = bounds
    }
    
    func highlight() {
        guard isSelectable else { return }
        titleLayer.foregroundColor = NSColor.white.cgColor
        titleLayer.font = PhotonFont.chromeCt(wght: 700)
    }
    
    func unhighlight() {
        titleLayer.foregroundColor = NSColor.white.withAlphaComponent(0.7).cgColor
        titleLayer.font = PhotonFont.chromeCt()
    }
    
    override func mouseUp(with e: NSEvent) {
        guard isSelectable else { return }
        onTap?()
    }
}

// ================================================================
//  MusicPanel - NSTextFieldDelegate extension
// ================================================================

extension MusicPanel: NSTextFieldDelegate {
    public func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.insertNewline(_:)) {
            if let tf = control as? NSTextField {
                commitPlaylist(tf)
            }
            return true
        }
        return false
    }
}

// MARK: - MusicController.swift

// ================================================================
//  Data models
// ================================================================

struct MusicItem {
    let title: String
    let source: String   // "archive" | "bandcamp"
    let index: Int
    let cacheIdx: Int
    let cover: String?
}

struct TrackItem {
    let n: Int
    let title: String
    let duration: String
    let streamUrl: String?  // bandcamp only; nil for archive
}

struct PlaylistEntry {
    let cacheIdx: Int
    let title: String
    let source: String
    let cover: String?
}

struct Playlist {
    let id: String
    var name: String
    var items: [PlaylistEntry]
}

struct QueueItem {
    let title: String
    let url: String
    let coverUrl: String?
    let source: String
    let cacheIdx: Int
    let trackN: Int?
}

// ── results routing ─────────────────────────────────────────────
// mus2 answers "search", "menu" and "refresh" with a "results" payload.
// Library listings (menu/refresh) carry no tag; every search is sent with a
// monotonically increasing request tag that mus2 echoes back, so each search
// reply is attributed to its request by identity, not by position. Only the
// newest search's reply is delivered; older or unknown tags are dropped,
// never routed to the library. Cross-restart replies are rejected by the
// generation latch above; the tag sequence is never reset, so a leaked old
// reply can never collide with a live request.
// Main-thread only: commands and replies all run on main.

public enum MusicResultsSource: Equatable {
    case library
    case search(String)
}

public enum MusicResultsDecision: Equatable {
    case updateLibrary
    case showSearch
    case drop
}

public struct MusicResultsRouting {
    public private(set) var latestSearchTag = 0

    public init() {}

    // The next search request tag. Monotonic for the controller's lifetime;
    // a tag consumed by a failed send never produces a reply and blocks nothing.
    public mutating func nextSearchTag() -> Int {
        latestSearchTag &+= 1
        return latestSearchTag
    }

    // Classify one results payload. Every search the frontend sends carries a
    // request tag and the bundled mus2 always echoes it, so a search reply
    // without a tag is not a legacy case to accept but a malformed payload to
    // drop; the same holds for a tag key that is present but not an Int. A
    // library listing carries neither key (mus2 menu/refresh emit paths).
    public func classify(tag: Int?, tagPresent: Bool, query: String?) -> MusicResultsSource? {
        if tagPresent {
            guard let tag, tag == latestSearchTag, let query else { return nil }
            return .search(query)
        }
        guard query == nil else { return nil }
        return .library
    }

    // A search reply is shown only while its query is still the current one
    // on the results screen; anything else is a stale or canceled search.
    // Library listings always update the library.
    public static func decide(_ source: MusicResultsSource, currentQuery: String, onResultsScreen: Bool) -> MusicResultsDecision {
        switch source {
        case .library: return .updateLibrary
        case .search(let q): return (q == currentQuery && onResultsScreen) ? .showSearch : .drop
        }
    }

    // Enter re-commits the visible query: skip the network only when its
    // results already answered on the results screen. A search that never
    // replied retries, and leaving the screen always re-dispatches.
    public static func shouldDispatch(query: String, lastDispatched: String?, lastReplied: Bool, onResultsScreen: Bool) -> Bool {
        guard query == lastDispatched, onResultsScreen else { return true }
        return !lastReplied
    }
}

// ================================================================
//  MusicController - mus2.py communication
// ================================================================

final class MusicController {

    var process: Process?
    private var stdinPipe: Pipe?
    private var stdoutPipe: Pipe?
    private let ipcPath: String

    private var currentTracks: [TrackItem] = []
    private var currentTrackN: Int = 0
    private var currentAlbumIdx: Int = 0
    private var currentSource: String = ""

    var currentDataMode: String = ""

    var isRunning: Bool {
        return process?.isRunning ?? false
    }

    // Callbacks - all fire on the main thread
    var onStatus:    ((String, String, String, Bool, String) -> Void)?
    var onResults:   (([MusicItem], MusicResultsSource) -> Void)?
    var onTracks: ((Int, String, String?, [TrackItem], String) -> Void)?   // albumIdx, title, cover, tracks
    var onInfo:      ((Int, String, String) -> Void)?                 // albumIdx, title, text
    var onMenu:      (([Playlist], Int, String) -> Void)?             // playlists, libCount, libTitle
    var onPlaylists: (([Playlist]) -> Void)?
    var onQueue:     (([QueueItem], Int) -> Void)?                    // items, currentIdx
    var onNowPlaying: ((String, String, Int) -> Void)?  // title, source, trackN

    /// Main-thread lifecycle failure state. Nil clears a previous launch error.
    var onLaunchError: ((String?) -> Void)?

    var onLocalLibraries: (([[String: Any]]) -> Void)?
    var onLocalItems: ((String, String, [[String: Any]]) -> Void)?  // path, name, items

    private let stdoutLock = NSLock()
    private var stdoutBuffer = Data()
    private var chunkBuffer: [Int: String] = [:]
    private var chunkTotal: Int = 0
    /// Bumped on every start() and stop(). Responses decoded for an older generation are dropped,
    /// so a queued reply from a stopped/restarted mus2 never reaches the UI callbacks.
    private var generation = 0
    private var quitDetached = false // main-thread-only terminal callback latch
    // Attributes each "results" reply by echoed request tag; no pending state.
    private var resultsRouting = MusicResultsRouting()

    init(ipcPath: String) {
        self.ipcPath = ipcPath
    }

    // MARK: - Lifecycle

    func start() {
        if process != nil { stop() }
        guard let mus2Path = GORResources.vendor()?.appendingPathComponent("mus2/mus2").path else {
            onLaunchError?("Music could not start: music resources are unavailable.")
            return
        }
        stdoutLock.lock(); generation += 1; let gen = generation; stdoutLock.unlock()
        let task = Process()
        task.executableURL = URL(fileURLWithPath: mus2Path)
        task.arguments = [ipcPath]
        stdinPipe  = Pipe()
        stdoutPipe = Pipe()
        task.standardInput  = stdinPipe
        task.standardOutput = stdoutPipe

        stdoutPipe?.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty, let self else { return }
            // TRAP-11: buffer raw Data to the newline, then decode complete
            // lines; a pipe read can split a UTF-8 character.
            self.stdoutLock.lock()
            // Generation and append share one critical section: a retired reader
            // must never prefix the next process's partial stdout line.
            guard self.generation == gen else { self.stdoutLock.unlock(); return }
            self.stdoutBuffer.append(data)
            if self.stdoutBuffer.count > 4 * 1_048_576 {
                self.stdoutBuffer.removeAll()
                self.stdoutLock.unlock()
                NSLog("[mus2] Discarded oversized unterminated stdout line")
                return
            }
            var lines: [String] = []
            while let nl = self.stdoutBuffer.firstIndex(of: 0x0A) {
                let line = String(data: self.stdoutBuffer[self.stdoutBuffer.startIndex..<nl], encoding: .utf8)
                self.stdoutBuffer.removeSubrange(self.stdoutBuffer.startIndex...nl)
                if let line { lines.append(line) }
            }
            self.stdoutLock.unlock()
            for line in lines { self.handleJSON(line, gen: gen) }
        }
        do { try task.run() } catch {
            stdoutPipe?.fileHandleForReading.readabilityHandler = nil
            stdinPipe = nil
            stdoutPipe = nil
            NSLog("[mus2] Failed to start: %@", String(describing: error))
            onLaunchError?("Music could not start: " + error.localizedDescription)
            return
        }
        process = task
        onLaunchError?(nil)
        QuitChildKiller.shared.register(task)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.localList()
            self?.requestMenu()
        }
    }

    func stop() {
        send("quit")
        stdoutLock.lock(); generation += 1; stdoutLock.unlock()
        stdoutPipe?.fileHandleForReading.readabilityHandler = nil
        if process?.isRunning == true { process?.terminate() }
        if let p = process { QuitChildKiller.shared.unregisterIfStopped(p) }
        process = nil
        stdinPipe = nil
        stdoutPipe = nil
        stdoutLock.lock()
        stdoutBuffer.removeAll()
        stdoutLock.unlock()
        chunkBuffer.removeAll()
        chunkTotal = 0
    }

    /// Quit-only detach. Never writes the input pipe or takes stdoutLock on
    /// main. The caller owns bounded termination of the returned known child.
    func detachForQuit() -> Process? {
        precondition(Thread.isMainThread)
        guard !quitDetached else { return nil }
        quitDetached = true
        let child = process
        stdoutPipe?.fileHandleForReading.readabilityHandler = nil
        process = nil
        if let child = child { QuitChildKiller.shared.unregisterIfStopped(child) } // live child stays registered; drain owns it
        stdinPipe = nil
        stdoutPipe = nil
        chunkBuffer.removeAll()
        chunkTotal = 0
        // An already-running reader may finish. Every UI callback is rejected
        // by the terminal latch; background buffer cleanup must not block main.
        DispatchQueue.global(qos: .utility).async { [self] in
            let deadline = ProcessInfo.processInfo.systemUptime + 0.1
            while !stdoutLock.try() {
                if ProcessInfo.processInfo.systemUptime >= deadline { return }
                Thread.sleep(forTimeInterval: 0.005)
            }
            generation += 1
            stdoutBuffer.removeAll()
            stdoutLock.unlock()
        }
        return child
    }

    // MARK: - Commands

    func search(_ query: String)           { send("search @\(resultsRouting.nextSearchTag()) \(query)") }

    func play(cacheIdx: Int) {
        currentTracks = []  // clear the playlist; let mpv manage it
        currentTrackN = 0
        currentSource = "archive"  // play carries no source; bandcamp also lands here
        send("play \(cacheIdx)")
    }

    func playTrack(cacheIdx: Int, n: Int)  { send("play_track \(cacheIdx) \(n)") }
    func browse(cacheIdx: Int)             { send("browse \(cacheIdx)") }
    func info(cacheIdx: Int)               { send("info \(cacheIdx)") }
    func pause()                           { send("pause") }

    func setDataMode(_ mode: String) {
        send("set_mode \(mode)")
    }

    func playTrackWithContext(cacheIdx: Int, n: Int, tracks: [TrackItem], source: String) {
        guard let index = tracks.firstIndex(where: { $0.n == n }) else { return }
        currentTracks = tracks
        currentTrackN = index
        currentAlbumIdx = cacheIdx
        currentSource = source
        send("play_track \(cacheIdx) \(n)")
        onNowPlaying?(tracks[index].title, source, n)
    }

    func prev() {
        guard !currentTracks.isEmpty else { send("prev"); return }
        let prevN = currentTrackN - 1
        guard prevN >= 0 else { return }
        currentTrackN = prevN
        let track = currentTracks[prevN]
        if currentSource == "local", let url = track.streamUrl {
            send("play_local \(url)")
        } else {
            send("play_track \(currentAlbumIdx) \(track.n)")
        }
        onNowPlaying?(track.title, currentSource, currentTrackN)
    }

    func next() {
        guard !currentTracks.isEmpty else { send("next"); return }
        let nextN = currentTrackN + 1
        guard nextN < currentTracks.count else { return }
        currentTrackN = nextN
        let track = currentTracks[nextN]
        if currentSource == "local", let url = track.streamUrl {
            send("play_local \(url)")
        } else {
            send("play_track \(currentAlbumIdx) \(track.n)")
        }
        onNowPlaying?(track.title, currentSource, currentTrackN)
    }

    func volume(_ delta: Int)              { send("vol \(delta)") }
    func requestStatus()                   { send("status") }
    func requestMenu()                     { send("menu") }
    func refresh()                         { send("refresh") }

    // ── Playlist ─────────────────────────────────────────────────
    func newPlaylist(name: String)                     { send("pl_new \(name)") }
    func addToPlaylist(id: String, cacheIdx: Int)      { send("pl_add \(id) \(cacheIdx)") }
    func removeFromPlaylist(id: String, itemIdx: Int)  { send("pl_remove \(id) \(itemIdx)") }
    func playPlaylist(id: String)                      { send("pl_play \(id)") }
    func listPlaylists()                               { send("pl_list") }
    func deletePlaylist(id: String) { send("pl_delete \(id)") }

    // ── Queue ────────────────────────────────────────────────────
    func queueAlbum(cacheIdx: Int)              { send("q_add \(cacheIdx)") }
    func queueTrack(cacheIdx: Int, trackN: Int) { send("q_add_track \(cacheIdx) \(trackN)") }
    func clearQueue()                           { send("q_clear") }
    func queueList()                            { send("q_list") }
    func queueNext()                            { send("q_next") }

    func localList()                          { send("local_list") }
    func localAdd(path: String)               { send("local_add \(path)") }
    func localRemove(path: String)            { removeLocalLibrary(path: path) }
    func localBrowse(path: String)            { send("local_browse \(path)") }

    func playLocal(path: String) {
        send("play_local \(path)")
    }

    func playLocalWithContext(path: String, tracks: [[String: Any]], trackN: Int) {
        guard tracks.indices.contains(trackN) else { return }
        currentTracks = tracks.enumerated().map { (i, t) in
            TrackItem(n: i, title: t["title"] as? String ?? "", duration: "", streamUrl: t["local_path"] as? String)
        }
        currentTrackN = trackN
        currentAlbumIdx = -1
        currentSource = "local"
        send("play_local \(path)")
        // The backend consumes stdin commands in order. Append once, from one
        // owner, after play_local rather than racing an arbitrary timer.
        for track in tracks.dropFirst(trackN + 1) {
            if let nextPath = track["local_path"] as? String { send("queue_local \(nextPath)") }
        }
        onNowPlaying?(tracks[trackN]["title"] as? String ?? "", "local", trackN)
    }

    /// "remove from library" (owner 2026-12-02 01:13: a local entry "... .mp3.part" could not be removed). The bundled mus2 binary splits
    /// every command line at spaces and compares only the first word with the stored path, so a path with a space never matched and
    /// the entry came back on the next listing. gor removes the entry from mus2's own list file (same path mus2 reads on every
    /// local_list) and asks for the list again; mus2.py is fixed too, for the next mus2 build. A path that is not a stored root
    /// (an album folder inside a library) goes to mus2 as before.
    private func removeLocalLibrary(path: String) {
        if Self.removeStoredLocalLibrary(path: path) { localList() } else { send("local_remove \(path)") }
    }
    static func removeStoredLocalLibrary(path: String) -> Bool {
        let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".config/mus2/local_libraries.json")
        guard let data = try? Data(contentsOf: url),
              let libs = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] else { return false }
        let kept = libs.filter { ($0["path"] as? String) != path }
        guard kept.count != libs.count,
              let out = try? JSONSerialization.data(withJSONObject: kept, options: [.prettyPrinted]) else { return false }
        do { try out.write(to: url, options: .atomic) } catch { return false }
        return true
    }

    func queueLocal(path: String) { send("q_add_local \(path)") }

    // MARK: - Private

    func send(_ command: String) {
        let line = command.replacingOccurrences(of: "\r", with: " ").replacingOccurrences(of: "\n", with: " ")
        guard isRunning, let data = (line + "\n").data(using: .utf8) else { return }
        stdinPipe?.fileHandleForWriting.write(data)
    }

    func sendRaw(_ cmd: String) { send(cmd) }

    private func handleJSON(_ line: String, gen: Int) {
        guard let data = line.data(using: .utf8),
              let obj  = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let cmd  = obj["cmd"] as? String else { return }

        DispatchQueue.main.async { [weak self] in
            guard let self, !self.quitDetached, self.generation == gen else { return }
            switch cmd {

            case "results":
                guard let raw = obj["items"] as? [[String: Any]] else { return }
                let items = raw.enumerated().compactMap { (i, d) -> MusicItem? in
                    guard let title  = d["title"]  as? String,
                          let source = d["source"] as? String else { return nil }
                    return MusicItem(title: title, source: source, index: i,
                                     cacheIdx: d["cache_idx"] as? Int ?? i,
                                     cover: d["cover"] as? String)
                }
                let tag = obj["tag"] as? Int
                let echoedQuery = obj["q"] as? String
                guard let source = self.resultsRouting.classify(tag: tag, tagPresent: obj["tag"] != nil, query: echoedQuery) else { return }
                self.onResults?(items, source)

            case "tracks":
                guard let albumIdx = obj["album_idx"] as? Int,
                      let title    = obj["title"]     as? String,
                      let raw      = obj["items"]     as? [[String: Any]] else { return }
                let cover = obj["cover"] as? String
                let source = obj["source"] as? String ?? "archive"
                let tracks = raw.map { d in
                    TrackItem(n:          d["n"]          as? Int    ?? 0,
                              title:      d["title"]      as? String ?? "",
                              duration:   d["duration"]   as? String ?? "",
                              streamUrl:  d["stream_url"] as? String)
                }
                self.onTracks?(albumIdx, title, cover, tracks, source)

            case "chunk":
                guard let total = obj["total"] as? Int,
                      let index = obj["index"] as? Int,
                      let data  = obj["data"]  as? String else { return }
                guard total > 0, total <= 4096, index >= 0, index < total,
                      data.utf8.count <= 1_048_576 else {
                    chunkBuffer.removeAll(); chunkTotal = 0; return
                }
                if chunkTotal != total { chunkBuffer.removeAll(); chunkTotal = total }
                chunkBuffer[index] = data
                if chunkBuffer.values.reduce(0, { $0 + $1.utf8.count }) > 4 * 1_048_576 {
                    chunkBuffer.removeAll(); chunkTotal = 0; return
                }
                if chunkBuffer.count == total {
                    let full = (0..<total).compactMap { self.chunkBuffer[$0] }.joined()
                    chunkBuffer.removeAll()
                    chunkTotal = 0
                    self.handleJSON(full, gen: gen)
                }

            case "info":
                guard let albumIdx = obj["album_idx"] as? Int,
                      let title    = obj["title"]     as? String,
                      let text     = obj["text"]      as? String else { return }
                self.onInfo?(albumIdx, title, text)

            case "menu":
                let rawPls = obj["playlists"] as? [[String: Any]] ?? []
                let pls = rawPls.compactMap { Self.parsePlaylist($0) }
                let count = obj["library_count"] as? Int ?? 0
                let libTitle = obj["library_title"] as? String ?? "library"
                if let mode = obj["data_mode"] as? String { self.currentDataMode = mode }
                self.onMenu?(pls, count, libTitle)

            case "playlists":
                let rawPls = obj["playlists"] as? [[String: Any]] ?? []
                let pls = rawPls.compactMap { Self.parsePlaylist($0) }
                self.onPlaylists?(pls)

            case "queue":
                let rawQ = obj["items"] as? [[String: Any]] ?? []
                let items = rawQ.map { d in
                    QueueItem(title:    d["title"]     as? String ?? "",
                              url:      d["url"]       as? String ?? "",
                              coverUrl: d["cover_url"] as? String,
                              source:   d["source"]    as? String ?? "",
                              cacheIdx: d["cache_idx"] as? Int ?? -1,
                              trackN:   d["track_n"]   as? Int)
                }
                let current = obj["current"] as? Int ?? -1
                self.onQueue?(items, current)

            case "np":
                let title  = obj["title"]  as? String ?? ""
                let source = obj["source"] as? String ?? ""
                let trackN = obj["track_n"] as? Int ?? 0
                if currentTracks.isEmpty {
                    currentTrackN = trackN
                    currentSource = source
                }
                // WHY: no onNowPlaying here - context is owned by next/prev/playTrackWithContext
                onStatus?(title, "0", "0", false, "80")

            case "status":
                let title  = obj["title"]  as? String ?? ""
                let pos    = obj["pos"]    as? String ?? "0"
                let dur    = obj["dur"]    as? String ?? "0"
                let paused = obj["paused"] as? Bool   ?? false
                let vol    = obj["vol"]    as? String ?? "80"
                self.onStatus?(title, pos, dur, paused, vol)

            case "local_libraries":
                let libs = obj["libraries"] as? [[String: Any]] ?? []
                self.onLocalLibraries?(libs)

            case "local_items":
                let path  = obj["path"]  as? String ?? ""
                let name  = obj["name"]  as? String ?? ""
                let items = obj["items"] as? [[String: Any]] ?? []
                self.onLocalItems?(path, name, items)

            case "log":
                let _ = obj["msg"]
                let _ = obj["level"]

            default: break
            }
        }
    }

    private static func parsePlaylist(_ d: [String: Any]) -> Playlist? {
        guard let id   = d["id"]   as? String,
              let name = d["name"] as? String else { return nil }
        let rawItems = d["items"] as? [[String: Any]] ?? []
        let items = rawItems.map { e in
            PlaylistEntry(cacheIdx: e["cache_idx"] as? Int    ?? -1,
                          title:    e["title"]     as? String ?? "",
                          source:   e["source"]    as? String ?? "",
                          cover:    e["cover"]     as? String)
        }
        return Playlist(id: id, name: name, items: items)
    }
}

// MARK: - MusicModeController.swift
// MARK: - MusicModeController
// ================================================================
//  MusicModeController - music playback mode
// ================================================================
final class MusicModeController {
    private(set) var musicController: MusicController?
    private(set) var isMusicMode      = false
    private(set) var musicPanel: MusicPanel?
    private var musicCoverView: NSImageView?
    private weak var hostView: NSView?
    private let sidebarUI: SidebarUI
    private let spineUI: SpineUI
    private let ipcPath: String
    private let commands: MusicModeCommands
    private let getAppliedVideoFrame: () -> CGRect
    private let setAppliedVideoFrame: (CGRect) -> Void
    private let setAppliedVideoFrameWindowSize: (CGSize) -> Void
    private let setVideoDisplaySize: (Double, Double) -> Void
    /// gor 514: arms the one-shot opening fit on PPController with the
    /// given floor fraction (0.38 at music-mode exit).
    private let markOpeningFitPending: (Double) -> Void
    init(
        hostView: NSView,
        sidebarUI: SidebarUI,
        spineUI: SpineUI,
        ipcPath: String,
        commands: MusicModeCommands,
        getAppliedVideoFrame: @escaping () -> CGRect,
        setAppliedVideoFrame: @escaping (CGRect) -> Void,
        setAppliedVideoFrameWindowSize: @escaping (CGSize) -> Void,
        setVideoDisplaySize: @escaping (Double, Double) -> Void,
        markOpeningFitPending: @escaping (Double) -> Void
    ) {
        self.hostView = hostView
        self.sidebarUI = sidebarUI
        self.spineUI = spineUI
        self.ipcPath = ipcPath
        self.commands = commands
        self.getAppliedVideoFrame = getAppliedVideoFrame
        self.setAppliedVideoFrame = setAppliedVideoFrame
        self.setAppliedVideoFrameWindowSize = setAppliedVideoFrameWindowSize
        self.setVideoDisplaySize = setVideoDisplaySize
        self.markOpeningFitPending = markOpeningFitPending
    }
    func setup() {
        musicController = MusicController(ipcPath: ipcPath)
        musicController?.onStatus = { [weak self] title, _, _, _, _ in
            DispatchQueue.main.async {
                // A status already queued when music mode ends must not write the song back into the spine (owner 2026-12-02 15:02).
                if !title.isEmpty, self?.isMusicMode == true { self?.spineUI.setTitle(title) }
            }
        }
        if musicPanel == nil { setupMusicPanel() }
    }
    func panelFrame() -> CGRect {
        guard let hostView = hostView else { return .zero }
        let designPadL: CGFloat = (PhotonFont.designTwoDigitW / 2) + PhotonFont.designPad * 1.5
        let padL: CGFloat = PhotonFont.chromeValue(designPadL)
        let padR: CGFloat = IconBarFit.panelPadR(padL: designPadL)
        let padT: CGFloat = PhotonFont.chromeValue(PhotonFont.designPad / 2 + 2)
        let padB: CGFloat = padT
        let applied = getAppliedVideoFrame()
        let base    = (hostView as? PPController)?.stereoPanelBounds ?? (applied != .zero ? applied : hostView.bounds)
        return CGRect(x: base.minX + padL,
                      y: base.minY + padB,
                      width:  base.width  - padL - padR,
                      height: base.height - padT - padB)
    }
    func relayout() {
        if isMusicMode, let p = musicPanel { p.frame = panelFrame() }
    }
    private func setupMusicPanel() {
        guard let mc = musicController, let hostView = hostView else { return }
        let coverView = NSImageView(frame: hostView.bounds)
        coverView.imageScaling = .scaleProportionallyUpOrDown
        coverView.alphaValue   = 0
        coverView.wantsLayer   = true
        coverView.layer?.opacity = 0
        hostView.addSubview(coverView)
        musicCoverView = coverView
        let panel = MusicPanel(frame: panelFrame())
        panel.isHidden         = true
        panel.autoresizingMask = [.width, .height]
        panel.bind(controller: mc)
        panel.onClose         = { [weak self] in self?.toggleMusicMode() }
        panel.onScreenChange  = { [weak self] isListMode in self?.sidebarUI.isListMode = isListMode }
        panel.sidebarRef      = sidebarUI
        panel.onHoverCover    = { [weak self] urlString in self?.showCoverPreview(urlString) }
        panel.onHoverCoverEnd = { [weak self] in self?.hideCoverPreview() }
        hostView.addSubview(panel)
        musicPanel = panel
    }
    func showCoverPreview(_ urlString: String) {
        guard let coverView = musicCoverView, let hostView = hostView else { return }
        DispatchQueue.global(qos: .utility).async {
            guard let url = URL(string: urlString) else { return }
            let cacheDir = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent(".config/mus2/covers")
            try? FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)
            // I45: use a stable SHA-1 cache key, never Swift hashValue.
            let fname = cacheDir.appendingPathComponent("\(StableCacheKey.sha1(urlString)).jpg")
            if !FileManager.default.fileExists(atPath: fname.path) {
                guard let data = try? Data(contentsOf: url) else { return }
                try? data.write(to: fname)
            }
            guard let image = NSImage(contentsOf: fname) else { return }
            DispatchQueue.main.async {
                coverView.image = image
                coverView.frame = hostView.bounds
                NSAnimationContext.runAnimationGroup { ctx in
                    ctx.duration = 0.8
                    coverView.animator().alphaValue = 1.0
                }
            }
        }
    }
    func hideCoverPreview() {
        guard let coverView = musicCoverView else { return }
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.6
            coverView.animator().alphaValue = 0.0
        }
    }
    func toggleMusicMode() {
        guard let mc = musicController, let hostView = hostView else { return }
        if isMusicMode {
            let host = hostView as? PPController
            // 3D off first while music mode still owns the window (owner 2026-12-03 03:08, PPController.leaveStereoForMusicExit),
            // and the exit waits until 3D reports off (log 08:21: the 3D-off work landed after the exit's "stop" and cancelled the
            // exit ease). At most 1.5 s, then the exit runs anyway with a log line.
            if let host, host.vrModeEnabled, musicExitStereoWait == nil, !musicExitStereoGaveUp {
                host.leaveStereoForMusicExit()
                musicExitStereoWait = ProcessInfo.processInfo.systemUptime + 1.5
                waitForStereoOffThenExit(host)
                return
            }
            if musicExitStereoWait != nil { return }   // a second press while 3D is turning off
            musicExitStereoGaveUp = false
            host?.leaveStereoForMusicExit()
            // The film's or cover's aspect and crop do not survive the mode change (PPController.resetPictureAspectForModeChange).
            // Before the ease: the reset ends crop motion, which would otherwise stop gor-fit's exit spring.
            host?.resetPictureAspectForModeChange(enteringMusic: false)
            // gor-fit.lua sizes the next open itself; leaving music mode eases the square music window to the default player
            // size now (defaultPlayerFrameEase). The old 38% jump stays only without the script. 1.6 s later the host reads the
            // window and names in the log whether the ease landed (PPController.settleMusicExitWindow).
            let exitFrame = defaultPlayerFrame()
            commands.leaveMusicMode(ease: defaultPlayerFrameEase(exitFrame))
            if let exitFrame { host?.settleMusicExitWindow(target: exitFrame) }
            setVideoDisplaySize(0, 0)
            // gor 514: re-arm the one-shot opening fit with the music-exit
            // floor (0.38) so the restored video window follows the same
            // resolution-sensitive rule as a fresh open.
            markOpeningFitPending(PPController.gorFitScriptActive ? GorVideoFit.openBaselineFraction : GorVideoFit.musicExitBaselineFraction)
            setAppliedVideoFrame(.zero)
            setAppliedVideoFrameWindowSize(.zero)
            mc.stop()
            musicPanel?.isHidden = true
            sidebarUI.isListMode = false
            spineUI.setTitle("")
            (hostView as? PPController)?.clearPlaybackReadout()   // sidebar time and spine title come back empty, as at launch
        } else {
            let musicSize = 820
            // The film's aspect and crop do not carry into music mode: the UI frame comes from the 820x820 music window at once
            // (owner 2026-12-03 08:21: square window, 16:9 UI until the first song loaded).
            (hostView as? PPController)?.resetPictureAspectForModeChange(enteringMusic: true)
            setVideoDisplaySize(Double(musicSize), Double(musicSize))
            // The music window comes through gor-fit's ease with a start frame, like the exit (owner 2026-12-03 17:21), and the
            // host checks that the UI took it (PPController.settleMusicEntryWindow, log [music-entry]).
            let entryFrame = musicEntryFrame(size: musicSize)
            commands.enterMusicMode(size: musicSize, ease: defaultPlayerFrameEase(entryFrame))
            if let entryFrame { (hostView as? PPController)?.settleMusicEntryWindow(target: entryFrame) }
            mc.start()
            spineUI.setTitle("")
            musicPanel?.frame   = panelFrame()
            musicPanel?.isHidden = false
            musicPanel?.alphaValue = 1.0   // a panel faded out by the idle hide comes back visible on the next entry
            musicPanel?.needsLayout = true
            if let p = musicPanel { p.removeFromSuperview(); hostView.addSubview(p) }
        }
        isMusicMode.toggle()
        setAppliedVideoFrame(.zero)
        setAppliedVideoFrameWindowSize(.zero)
    }
    /// Default player frame after music mode: the launch baseline (--geometry=40%, gor-fit's FLOOR_FRACTION 0.40, the same
    /// GorVideoFit rule a 720p-class film opens with) for mpv's 16:9 idle picture, centred on the music window and kept inside the
    /// usable screen. from = the window's frame now, so gor-fit's spring starts where the window really is (the music size was
    /// set by a plain geometry write that gor-fit did not see). nil (no script, no window or screen, fullscreen) = no eased frame.
    /// Music exit with 3D on: the exit itself runs once 3D reports off (vrModeEnabled false) or 1.5 s have passed.
    private var musicExitStereoWait: TimeInterval?
    private var musicExitStereoGaveUp = false
    private func waitForStereoOffThenExit(_ host: PPController) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self, weak host] in
            guard let self, let deadline = self.musicExitStereoWait else { return }
            guard self.isMusicMode else { self.musicExitStereoWait = nil; return }
            if let host, host.vrModeEnabled, ProcessInfo.processInfo.systemUptime < deadline { self.waitForStereoOffThenExit(host); return }
            if host?.vrModeEnabled == true { self.musicExitStereoGaveUp = true; print("[music-exit] 3D still on after 1.5 s; leaving music mode anyway") }
            else { print("[music-exit] 3D off; leaving music mode") }
            self.musicExitStereoWait = nil
            self.toggleMusicMode()
        }
    }
    private func defaultPlayerFrame() -> NSRect? {
        guard PPController.gorFitScriptActive, (NSApp.delegate as? AppDelegate)?.playerFullscreenState != true,
              let win = hostView?.window, let screen = win.screen ?? NSScreen.main else { return nil }
        let vf = screen.visibleFrame
        let content = GorVideoFit.proposedOpenSize(videoW: 1280, videoH: 720, screenW: vf.width,
                                                   floorFraction: GorVideoFit.openBaselineFraction)
        guard content.w >= 1, content.h >= 1 else { return nil }
        let size = NSWindow.frameRect(forContentRect: NSRect(x: 0, y: 0, width: content.w, height: content.h),
                                      styleMask: GorOpeningFit.mpvWindowMask).size
        let f = win.frame
        let x = max(vf.minX, min(f.midX - size.width / 2, vf.maxX - size.width))
        let y = max(vf.minY, min(f.midY - size.height / 2, vf.maxY - size.height))
        return NSRect(x: x, y: y, width: size.width, height: size.height)
    }
    /// Music window at entry: size x size points (the music size; on the owner's display points and mpv pixels are equal, log
    /// 2026-12-03 16:20: osd 820x820 for the 820x820 write), centred on the window, inside the usable screen.
    private func musicEntryFrame(size: Int) -> NSRect? {
        guard PPController.gorFitScriptActive, (NSApp.delegate as? AppDelegate)?.playerFullscreenState != true,
              let win = hostView?.window, let screen = win.screen ?? NSScreen.main else { return nil }
        let vf = screen.visibleFrame
        let side = min(CGFloat(size), vf.width, vf.height)
        let f = win.frame
        let x = max(vf.minX, min(f.midX - side / 2, vf.maxX - side))
        let y = max(vf.minY, min(f.midY - side / 2, vf.maxY - side))
        return NSRect(x: x, y: y, width: side, height: side)
    }
    /// The exit ease as gor-fit's (to, from) geometries: to = defaultPlayerFrame, from = the window now.
    private func defaultPlayerFrameEase(_ target: NSRect?) -> (from: String, to: String)? {
        guard let target, let win = hostView?.window, let screen = win.screen ?? NSScreen.main,
              let to = GorOpeningFit.clampGeometry(frame: target, screen: screen),
              let from = GorOpeningFit.clampGeometry(frame: win.frame, screen: screen) else { return nil }
        return (from, to)
    }
    func closeMusicPanel() { toggleMusicMode() }
    func hitTest(_ pointInHostView: CGPoint) -> Bool {
        musicPanel.map { !$0.isHidden && $0.frame.contains(pointInHostView) } ?? false
    }
}

// MARK: - MusicRowLabel.swift
// ================================================================
//  MusicRowLabel - music row text
// ================================================================
final class MusicRowLabel: NSTextField {

    private var isHovered = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        isEditable       = false
        isBordered       = false
        drawsBackground  = false
        backgroundColor  = .clear
        textColor        = .white
        lineBreakMode    = .byTruncatingTail

        self.shadow = PPController.globalShadow

        addTrackingArea(NSTrackingArea(
            rect: .zero,
            options: [.activeAlways, .mouseEnteredAndExited, .mouseMoved, .inVisibleRect],
            owner: self, userInfo: nil
        ))

        // Set heat-listener (owner 2026-12-08): row labels come and go with browsing; weakLifetime makes the
        // entry prunable, an eternal no-op entry stopped iterating the fan-out list at 60 Hz.
        VariationBroadcaster.shared.addListener(weakLifetime: self) { [weak self] in
            guard let self = self else { return }
            self.updateVariation()
        }
    }

    required init?(coder: NSCoder) { fatalError() }

    private func updateVariation() {
        let engine = ScreenCaptureEngine.shared
        let color  = engine.currentColor(for: "subtitle") ?? .white
        let alpha: CGFloat = isHovered ? 1.0 : 0.7

        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.2
            ctx.allowsImplicitAnimation = true
            self.animator().textColor = color.withAlphaComponent(alpha)
            self.animator().font      = PhotonFont.chromeNsDriven(view: self, profile: .button)
        }
    }

    override func mouseEntered(with event: NSEvent) { isHovered = true;  updateVariation() }
    override func mouseExited(with event: NSEvent)  { isHovered = false; updateVariation() }

    override func mouseMoved(with event: NSEvent) {
        if let winPt = window?.contentView?.convert(event.locationInWindow, from: nil) {
            VariationBroadcaster.shared.update(windowPt: winPt)
        }
    }
}
