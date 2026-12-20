// Media/Transfer.swift
// Transfers: resolver, CDP session and ticket context.
// Uses: AppKit, Foundation, App, CommonCrypto, Darwin, Platform, Session, Stereo
// Engine: none
import AppKit
import Foundation
import CommonCrypto
import Darwin

// MARK: - TransferResolver.swift

// ================================================================
//  TransferResolver.swift - CDPSession lifecycle for transfer links
//  (gofile, transfer.it, mega, drive, pixeldrain) plus the archive.org
//  catalogue and resolver
//  Owns: gor.archive.cdp serial queue, the single CDPSession,
//  ArchiveOrgCatalogue disk state, archive.org HTTP fetches
//  Contract: one CDP operation at a time on the serial queue; the
//  session survives the root fetch for subfolder navigation; catalogue
//  data is append-only, never re-fetched once written
//  Not here: CDP command mechanics (CDPSession.swift)
// ================================================================

// ================================================================
//  TransferResolver - one CDPSession at a time on a serial queue
// ================================================================

// WARP is a system-wide tunnel. Only gor-created connections may be undone.
// Keep this list in one place when a new host requires the tunnel.
final class TunnelForBlockedHosts {
    static let shared = TunnelForBlockedHosts()
    private let exactHosts: Set<String> = ["gofile.io", "api.gofile.io"]
    private let storeSuffix = ".gofile.io" // region-specific store-* hosts

    func needsTunnel(_ rawURL: String) -> Bool {
        let address = rawURL.hasPrefix("gofile-folder::")
            ? "https://gofile.io/d/" + String(rawURL.dropFirst("gofile-folder::".count))
            : rawURL
        guard let host = URLComponents(string: address)?.host?.lowercased() else { return false }
        return exactHosts.contains(host) ||
            ((host.hasPrefix("store-") || host.hasPrefix("file-")) && host.hasSuffix(storeSuffix))
    }

    // Inject a fake runner in a test without installing warp-cli.
    var run: (_ arguments: [String], _ timeout: TimeInterval) -> (Int32, String)? = TunnelForBlockedHosts.shellRun
    private let lock = NSRecursiveLock()
    private let eventQueue = DispatchQueue(label: "gor.warp.playback", qos: .utility)
    private var connectedByGOR = false
    private var resolving = 0
    private var playing = false
    private var browsing = false
    private var waitingForLoad = false
    private var quit = false

    private static func shellRun(_ arguments: [String], _ timeout: TimeInterval) -> (Int32, String)? {
        let process = Process()
        let paths = ["/usr/local/bin/warp-cli", "/opt/homebrew/bin/warp-cli", "/usr/bin/warp-cli"]
        if let installed = paths.first(where: { FileManager.default.isExecutableFile(atPath: $0) }) {
            process.executableURL = URL(fileURLWithPath: installed)
            process.arguments = arguments
        } else {
            process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
            process.arguments = ["warp-cli"] + arguments
        }
        let output = Pipe()
        process.standardOutput = output
        process.standardError = output
        let done = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in done.signal() }
        do { try process.run() } catch { return nil }
        if done.wait(timeout: .now() + timeout) == .timedOut {
            process.terminate()
            return nil
        }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self))
    }

    private enum Status { case connected, disconnected, unknown }
    private func status() -> Status {
        guard let (code, text) = run(["status"], 3), code == 0 else { return .unknown }
        // Match only a status field; "Disconnected" contains "Connected".
        let lines = text.split(whereSeparator: \.isNewline).map {
            $0.trimmingCharacters(in: .whitespaces).lowercased()
        }
        for line in lines where line.hasPrefix("status:") || line.hasPrefix("status update:") {
            let value = line.components(separatedBy: ":").dropFirst().joined(separator: ":")
                .trimmingCharacters(in: .whitespaces)
            if value == "connected" || value.hasPrefix("connected ") { return .connected }
            if value == "disconnected" || value.hasPrefix("disconnected ") { return .disconnected }
        }
        return .unknown
    }

    @discardableResult func beginResolution(for url: String) -> Bool {
        guard needsTunnel(url) else { return true }
        lock.lock(); defer { lock.unlock() }
        guard !quit else { return false }
        resolving += 1
        // Set gofile-direct (owner's network check 2026-12-06 01:14: WARP off: api.gofile.io 200, gofile.io 200; WARP on:
        // both time out after 10 s). Gofile is reached without the tunnel when it answers directly; WARP is only the fallback.
        let current: Status = status()
        if current != .connected, !Thread.isMainThread {
            let direct: String = gofileAnswer()
            if direct.hasPrefix("HTTP") {
                print("[warp] Gofile answers without the tunnel (api.gofile.io \(direct)); gor does not connect WARP")
                return true
            }
            print("[warp] Gofile does not answer directly (\(direct)); trying the tunnel")
        }
        switch current {
        case .connected:
            browsing = true
            print("[warp] tunnel already connected (\(connectedByGOR ? "by gor" : "outside gor"))")
            confirmGofile()
            return true
        case .unknown:
            resolving -= 1
            Diag.log("[WARP] warp-cli missing or status unknown; blocked host needs WARP")
            print("[warp] warp-cli missing or its status is unknown; Gofile needs WARP")
            return false
        case .disconnected: break
        }
        guard let (code, _) = run(["connect"], 4), code == 0 else {
            resolving -= 1
            Diag.log("[WARP] connect failed; blocked host needs WARP")
            print("[warp] warp-cli connect failed; Gofile needs WARP")
            return false
        }
        connectedByGOR = true
        let deadline = Date().addingTimeInterval(15)
        while Date() < deadline {
            if status() == .connected {
                browsing = true
                print("[warp] gor connected the tunnel for Gofile")
                confirmGofile()
                return true
            }
            Thread.sleep(forTimeInterval: 0.5)
        }
        resolving -= 1
        Diag.log("[WARP] connect timed out after 15s; blocked host needs WARP")
        print("[warp] the tunnel did not connect within 15 s; Gofile needs WARP")
        restoreIfIdle()
        return false
    }

    func endResolution() {
        lock.lock(); defer { lock.unlock() }
        resolving = max(0, resolving - 1)
        restoreAfterGrace()
    }

    // Called before loadfile. A second blocked-host load preserves the tunnel.
    func willLoad(_ url: String) {
        lock.lock(); defer { lock.unlock() }
        let blocked = needsTunnel(url)
        playing = blocked
        browsing = blocked
        waitingForLoad = blocked
        restoreIfIdle()
    }

    func fileLoaded() {
        eventQueue.async { [self] in
            lock.lock(); defer { lock.unlock() }
            waitingForLoad = false
        }
    }

    func browserClosed() {
        lock.lock(); defer { lock.unlock() }
        browsing = false
        restoreAfterGrace()
    }

    func fileEnded(reason: String) {
        eventQueue.async { [self] in
            lock.lock(); defer { lock.unlock() }
            // mpv emits end-file(stop) for the replaced item before file-loaded.
            guard !waitingForLoad else { return }
            if reason == "error" { Diag.log("[WARP] blocked-host playback ended with mpv error") }
            playing = false
            restoreIfIdle()
        }
    }

    func stopOrQuit() {
        lock.lock(); defer { lock.unlock() }
        playing = false
        browsing = false
        waitingForLoad = false
        restoreIfIdle()
    }

    func shutdown() {
        lock.lock(); defer { lock.unlock() }
        quit = true
        resolving = 0
        playing = false
        browsing = false
        waitingForLoad = false
        restoreIfIdle()
    }

    // Set gofile-warp (owner 2026-12-06 00:26 and 01:00: Gofile items do not open, then the folder no longer lists). Choosing a
    // file closes the browser panel and ends its capture before playMedia marks playback, so the immediate release here dropped
    // gor's tunnel just before mpv opened the store link. The release now waits 20 s for that load to claim the tunnel.
    private func restoreAfterGrace() {
        eventQueue.asyncAfter(deadline: .now() + 20) { [self] in
            lock.lock(); defer { lock.unlock() }
            restoreIfIdle()
        }
    }

    private final class ProbeAnswer {
        private let lock = NSLock()
        private var text: String = "no answer within 7 s"
        func set(_ value: String) { lock.lock(); text = value; lock.unlock() }
        func get() -> String { lock.lock(); defer { lock.unlock() }; return text }
    }

    // Set gofile-warp: any HTTP answer from api.gofile.io means the tunnel carries Gofile; the reply starts with "HTTP".
    private func gofileAnswer() -> String {
        guard let address = URL(string: "https://api.gofile.io/") else { return "invalid check address" }
        var request = URLRequest(url: address, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 6)
        request.httpMethod = "HEAD"
        let session: URLSession = URLSession(configuration: URLSessionConfiguration.ephemeral)
        let answer: ProbeAnswer = ProbeAnswer()
        let done: DispatchSemaphore = DispatchSemaphore(value: 0)
        session.dataTask(with: request) { _, response, error in
            if let http = response as? HTTPURLResponse { answer.set("HTTP \(http.statusCode)") }
            else { answer.set("no HTTP answer: \(error?.localizedDescription ?? "unknown")") }
            done.signal()
        }.resume()
        _ = done.wait(timeout: .now() + 7)
        session.invalidateAndCancel()
        return answer.get()
    }

    // Set gofile-warp: "connected" from warp-cli is not proof that Gofile answers; a tunnel gor opened is reconnected once.
    private func confirmGofile() {
        if Thread.isMainThread { print("[warp] api.gofile.io check skipped on the main thread"); return }
        let first: String = gofileAnswer()
        print("[warp] api.gofile.io through the tunnel: \(first)")
        if first.hasPrefix("HTTP") { return }
        guard connectedByGOR else {
            print("[warp] the tunnel was connected outside gor, so gor leaves it as it is; Gofile may not answer")
            return
        }
        print("[warp] Gofile does not answer through gor's tunnel; reconnecting it once")
        _ = run(["disconnect"], 4)
        _ = run(["connect"], 4)
        let deadline: Date = Date().addingTimeInterval(15)
        while Date() < deadline, status() != .connected { Thread.sleep(forTimeInterval: 0.5) }
        let second: String = gofileAnswer()
        print("[warp] after reconnecting: api.gofile.io \(second)")
        if second.hasPrefix("HTTP") { return }
        // Set gofile-direct: a tunnel gor opened that does not carry Gofile is closed again; the direct route is checked.
        _ = run(["disconnect"], 4)
        let deadline2: Date = Date().addingTimeInterval(8)
        while Date() < deadline2, status() == .connected { Thread.sleep(forTimeInterval: 0.5) }
        connectedByGOR = false
        print("[warp] gor's tunnel does not carry Gofile, so gor disconnected it; direct: api.gofile.io \(gofileAnswer())")
    }

    private func restoreIfIdle() {
        guard connectedByGOR, resolving == 0, !playing, !browsing, !waitingForLoad else { return }
        // User may have manually changed WARP while gor was playing.
        if status() == .connected {
            guard let (code, _) = run(["disconnect"], 4), code == 0 else {
                Diag.log("[WARP] disconnect failed; gor-created tunnel remains connected")
                print("[warp] disconnect failed; gor's tunnel stays connected")
                return
            }
            print("[warp] nothing uses Gofile; gor disconnected its tunnel")
        }
        connectedByGOR = false
    }
}

final class TransferResolver {
    private let queue = DispatchQueue(label: "gor.archive.cdp", qos: .userInitiated)
    private var session: CDPSession?
    // Read on worker queues, written by cancel() on main.
    private let isCancelledLock = NSLock()
    private var _isCancelled = false
    private var isCancelled: Bool {
        get { isCancelledLock.lock(); defer { isCancelledLock.unlock() }; return _isCancelled }
        set { isCancelledLock.lock(); _isCancelled = newValue; isCancelledLock.unlock() }
    }
    
    func fetchFiles(url: String, completion: @escaping ([ArchiveFile], String?) -> Void) {
        isCancelled = false
        if url.hasPrefix("gor-archive-container:") {
            ArchiveContainerBrowser.resolve(url) { files, error in
                DispatchQueue.main.async { completion(files, error) }
            }
            return
        }

        guard let linkType = CDPSession.classifyURL(url) else {
            DispatchQueue.main.async { completion([], nil) }
            return
        }

        switch linkType {
        case .gofileDirect:
            DispatchQueue.main.async { completion([], nil) }
            return

        case .gofile(let contentId):
            // WHY: api.gofile.io is unreachable from this network, so the
            // CDP path reads the file list from the gofile.io/d/<id> page's
            // own DOM in headless Chrome - needs a live DevTools session.
            session?.terminate(); session = nil
            let session = CDPSession()
            self.session = session
            queue.async { [weak self] in
                guard let self, !self.isCancelled else {
                    DispatchQueue.main.async { completion([], nil) }
                    return
                }
                guard TunnelForBlockedHosts.shared.beginResolution(for: url) else {
                    DispatchQueue.main.async { completion([], "Gofile needs WARP to connect") }
                    return
                }
                do {
                    try session.start()
                    session.resolveGofileFilesCDP(contentId: contentId, transferURL: url) { files, errorMessage in
                        TunnelForBlockedHosts.shared.endResolution()
                        DispatchQueue.main.async { completion(files, errorMessage) }
                    }
                } catch {
                    TunnelForBlockedHosts.shared.endResolution()
                    print("❌ TransferResolver.fetchFiles (.gofile/CDP): \(error.localizedDescription)")
                    session.terminate()
                    self.session = nil
                    DispatchQueue.main.async { completion([], nil) }
                }
            }
            return

        case .gofileFolder(let contentId):
            // same as .gofile; the contentId is the tapped folder's own id
            // (gofile folders are self-contained UUIDs, no parent handle)
            session?.terminate(); session = nil
            let session = CDPSession()
            self.session = session
            queue.async { [weak self] in
                guard let self, !self.isCancelled else {
                    DispatchQueue.main.async { completion([], nil) }
                    return
                }
                guard TunnelForBlockedHosts.shared.beginResolution(for: url) else {
                    DispatchQueue.main.async { completion([], "Gofile needs WARP to connect") }
                    return
                }
                do {
                    try session.start()
                    session.resolveGofileFilesCDP(contentId: contentId, transferURL: url) { files, errorMessage in
                        TunnelForBlockedHosts.shared.endResolution()
                        DispatchQueue.main.async { completion(files, errorMessage) }
                    }
                } catch {
                    TunnelForBlockedHosts.shared.endResolution()
                    print("❌ TransferResolver.fetchFiles (.gofileFolder/CDP): \(error.localizedDescription)")
                    session.terminate()
                    self.session = nil
                    DispatchQueue.main.async { completion([], nil) }
                }
            }
            return

        case .googleDriveFolder(let folderId):
            session?.terminate(); session = nil
            let session = CDPSession()
            session.resolveDriveFolder(folderId: folderId) { driveFiles in
                let files = driveFiles.map { dict in
                    let isFolder = dict["folder"] == "true"
                    let url = isFolder ? "https://drive.google.com/drive/folders/\(dict["id"] ?? "")" : "\(ArchiveConfig.driveDownloadTemplate)\(dict["id"] ?? "")"
                    return ArchiveFile(
                        name: dict["name"] ?? "Unknown",
                        size: isFolder ? "📁" : "",
                        elementId: dict["id"] ?? "",
                        transferURL: url,
                        isFolder: isFolder
                    )
                }
                DispatchQueue.main.async { completion(files, nil) }
            }
            return

        case .googleDriveFile(let fileId):
            session?.terminate(); session = nil
            let file = ArchiveFile(
                name: "Drive File",
                size: "",
                elementId: fileId,
                transferURL: "\(ArchiveConfig.driveDownloadTemplate)\(fileId)", isFolder: false
            )
            DispatchQueue.main.async { completion([file], nil) }
            return

        case .transferItFolder(_, _):
            // keep the current session - M.d is already in memory
            guard let session = self.session else {
                DispatchQueue.main.async { completion([], nil) }
                return
            }
            session.fetchFileList(transferURL: url) { files in
                DispatchQueue.main.async { completion(files, nil) }
            }
            return

        case .transferIt:
            session?.terminate(); session = nil
            break

        case .megaFolder(_, _):
            // Mega.nz subfolder — reuse existing session, M.d already in memory.
            // Fully independent of transfer.it's session/state.
            guard let session = self.session else {
                DispatchQueue.main.async { completion([], nil) }
                return
            }
            session.fetchFileList(transferURL: url) { files in
                DispatchQueue.main.async { completion(files, nil) }
            }
            return

        case .mega:
            // Mega.nz root link — fresh session, falls through to the generic
            // CDP-start block below (same as .transferIt does).
            session?.terminate(); session = nil
            break

        case .megaFile(let handle, _):
            // Single-file mega link — one placeholder row, no CDP. The megajs
            // relay resolves the real name/size/key from the link at play time.
            session?.terminate(); session = nil
            let file = ArchiveFile(name: "MEGA file \(handle)", size: "", elementId: handle, transferURL: url, isFolder: false)
            DispatchQueue.main.async { completion([file], nil) }
            return
            
        case .pixeldrain(let fileId):
            session?.terminate(); session = nil
            guard let url = URL(string: "https://pixeldrain.com/api/file/\(fileId)/info") else {
                DispatchQueue.main.async { completion([], nil) }
                return
            }
            URLSession.shared.dataTask(with: url) { data, _, _ in
                guard let data = data,
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                    DispatchQueue.main.async { completion([], nil) }
                    return
                }
                let name = json["name"] as? String ?? "Unknown"
                let sizeBytes = json["size"] as? Int64 ?? 0
                let sizeStr = sizeBytes > 0 ? ByteCountFormatter.string(fromByteCount: sizeBytes, countStyle: .file) : ""
                let downloadURL = "https://pixeldrain.com/api/file/\(fileId)?download"
                let file = ArchiveFile(name: name, size: sizeStr, elementId: fileId, transferURL: downloadURL, isFolder: false)
                DispatchQueue.main.async { completion([file], nil) }
            }.resume()
            return

        case .archiveOrgProfile:
            // Profile links never reach fetchFiles — ArchiveBrowser resolves
            // them through TransferResolver.fetchArchiveOrgProfileItems
            // first (to build the year/creator/language/subject filter
            // tree) and only calls fetchFiles per-item afterward via
            // .archiveOrgItem. Landing here means something skipped that
            // step; nothing to do but report empty.
            DispatchQueue.main.async { completion([], nil) }
            return

        case .archiveOrgItem(let identifier):
            session?.terminate(); session = nil
            ArchiveOrgResolver.resolveItem(identifier: identifier) { files, errorMessage in
                DispatchQueue.main.async { completion(files, errorMessage) }
            }
            return
        }

        // transfer.it / mega root: start CDP (fetchFileList dispatches by LinkType)
        queue.async { [weak self] in
            guard let self, !self.isCancelled else {
                DispatchQueue.main.async { completion([], nil) }
                return
            }

            let session = CDPSession()
            self.session = session

            do {
                try session.start()
                let sem = DispatchSemaphore(value: 0)
                var files: [ArchiveFile] = []

                session.fetchFileList(transferURL: url) { result in
                    files = result
                    sem.signal()
                }

                sem.wait()
                // keep the session after the root fetch - subfolders reuse it
                DispatchQueue.main.async {
                    completion(files, nil)
                }
            } catch {
                print("❌ TransferResolver.fetchFiles: \(error.localizedDescription)")
                session.terminate()
                self.session = nil
                DispatchQueue.main.async { completion([], nil) }
            }
        }
    }
    
    // Capture requests and CDP callbacks are main-queue-owned. Startup stays
    // on the worker queue; a timed-out startup is retired when it returns.
    private final class CaptureRequest {
        let completion: (String?) -> Void
        let captureID = UUID()
        var reusedSession: CDPSession?
        private let finishedLock = NSLock()
        private var _finished = false
        var finished: Bool {
            get { finishedLock.lock(); defer { finishedLock.unlock() }; return _finished }
            set { finishedLock.lock(); _finished = newValue; finishedLock.unlock() }
        }
        var session: CDPSession?
        var startupComplete = false
        var tunnelHeld = false
        init(completion: @escaping (String?) -> Void) { self.completion = completion }
    }
    private var activeCapture: CaptureRequest?

    private func finishCapture(_ request: CaptureRequest, url: String?) {
        dispatchPrecondition(condition: .onQueue(.main))
        guard !request.finished else { return }
        request.finished = true
        request.reusedSession?.cancelCapture(request.captureID)
        request.reusedSession = nil
        if activeCapture === request { activeCapture = nil }
        if request.startupComplete, let owned = request.session {
            owned.retireCaptureTransport()
            if session === owned { session = nil }
            request.session = nil
        }
        if request.tunnelHeld {
            request.tunnelHeld = false
            TunnelForBlockedHosts.shared.endResolution()
        }
        request.completion(url)
    }

    private static func isArchiveDownload(_ value: String) -> Bool {
        guard let parts = URLComponents(string: value),
              let scheme = parts.scheme?.lowercased(),
              scheme == "https" || scheme == "http",
              parts.host?.lowercased() == "archive.org",
              parts.user == nil, parts.password == nil else { return false }
        let path = parts.percentEncodedPath.split(separator: "/", omittingEmptySubsequences: false)
        return path.count >= 4 && path[0].isEmpty && path[1] == "download"
            && !path[2].isEmpty && path[3...].allSatisfy { !$0.isEmpty }
    }

    func captureURL(transferURL: String,
                    elementId: String,
                    completion: @escaping (String?) -> Void) {
        dispatchPrecondition(condition: .onQueue(.main))
        if let previous = activeCapture { finishCapture(previous, url: nil) }
        let request = CaptureRequest(completion: completion)
        activeCapture = request
        let completion: (String?) -> Void = { [weak self, request] url in
            DispatchQueue.main.async { TransferTicketContext.remember(url:url,shareURL:transferURL,node:elementId); self?.finishCapture(request,url:url) }
        }
        // Includes Chromium's nominal 10s startup and the longest CDP
        // capture timeout (Gofile: 25s), plus scheduling margin.
        DispatchQueue.main.asyncAfter(deadline: .now() + 15 + max(25, ArchiveConfig.urlCaptureTimeout)) { [weak self, request] in
            self?.finishCapture(request, url: nil)
        }
        Diag.log("🚨 [DEBUG] captureURL ENTERED transferURL=\(transferURL) elementId=\(elementId) thread=\(Thread.isMainThread ? "main" : "background")")
        isCancelled = false

        // archive.org file URL - already the direct playable link; checked
        // first so a leftover transfer.it/mega session never touches it
        if Self.isArchiveDownload(transferURL) {
            DispatchQueue.main.async { completion(transferURL) }
            return
        }

        // mega: the megajs relay resolves the share, node keys and CDN URL
        // from the link itself — no CDP capture, no "g" XHR, no session.
        if let megaType = CDPSession.classifyURL(transferURL) {
            switch megaType {
            case .mega, .megaFolder, .megaFile:
                DispatchQueue.main.async { completion(transferURL) }
                return
            default: break
            }
        }

        // reuse the current session for transfer.it / mega (M.d already loaded)
        if let existingSession = self.session,
           let linkType = CDPSession.classifyURL(transferURL) {
            switch linkType {
            case .transferIt, .transferItFolder:
                request.reusedSession = existingSession
                existingSession.captureSignedURL(transferURL: transferURL, elementId: elementId,
                                                 captureID: request.captureID, completion: completion)
                return
            case .gofile, .gofileDirect:
                // 260930.1: keep the listing's account/cookie jar across the
                // video and every companion. Fresh Chromium profiles create
                // different guest accounts and their URLs cannot share headers.
                request.reusedSession = existingSession
                existingSession.captureSignedURL(transferURL: transferURL, elementId: elementId,
                                                 captureID: request.captureID, completion: completion)
                return
            case .mega, .megaFolder:
                // Mega.nz — reuse existing session, same reasoning as transfer.it:
                // M.d is already loaded in the browser's memory from fetchFiles.
                request.reusedSession = existingSession
                existingSession.captureSignedURL(transferURL: transferURL, elementId: elementId,
                                                 captureID: request.captureID, completion: completion)
                return
            default: break
            }
        }
        // fresh session for everything else
        Diag.log("🚨 [DEBUG] before session?.retireCaptureTransport() — session is \(session == nil ? "nil" : "non-nil")")
        session?.retireCaptureTransport()
        session = nil
        Diag.log("🚨 [DEBUG] after session terminate/nil")
        
        if transferURL.contains("uc?export=download") && !transferURL.contains("drive.usercontent.google.com") {
            print("🔗 Drive direct download: \(transferURL)")
            DispatchQueue.main.async { completion(transferURL) }
            return
        }
        
        guard let linkType = CDPSession.classifyURL(transferURL) else {
            Diag.log("🚨 [DEBUG] classifyURL returned nil for \(transferURL)")
            DispatchQueue.main.async { completion(nil) }
            return
        }
        Diag.log("🚨 [DEBUG] classifyURL resolved to: \(linkType)")
        
        switch linkType {
        case .gofileDirect(let signed):
            let parts = signed.components(separatedBy: "::")
            let token = parts.count > 2 ? parts[1] : ""
            let cdnURL = parts.count > 2 ? parts[2...].joined(separator: "::") : (parts.count > 1 ? parts[1] : "")
            if cdnURL.isEmpty {
                DispatchQueue.main.async { completion(nil) }
            } else if token.isEmpty {
                DispatchQueue.main.async { completion(cdnURL) }
            } else {
                // Set gofile-play: no browser is open on this path, so the checked choice starts from the account token alone.
                print("[gofile] play: no listing browser is open; account token cookie only")
                GofilePlayback.choose(url: cdnURL, token: token, browserCookie: "accountToken=\(token)",
                                      browserUserAgent: "") { signed in completion(signed) }
            }
            return
            
        case .gofile:
            Diag.log("🚨 [DEBUG] .gofile case — break, falling through to queue.async")
            break

        case .gofileFolder:
            // folders are not downloadable - a folder tap should re-run
            // fetchFiles, so landing here means a UI mistake; return nil
            Diag.log("🚨 [DEBUG] .gofileFolder — not downloadable, returning nil")
            DispatchQueue.main.async { completion(nil) }
            return
            
        case .googleDriveFile:
            break
            
        case .googleDriveFolder:
            let downloadURL = "\(ArchiveConfig.driveDownloadTemplate)\(elementId)"
            print("🔗 Drive download: \(downloadURL)")
            DispatchQueue.main.async { completion(downloadURL) }
            return
            
        case .transferItFolder:
            if let existingSession = self.session {
                request.reusedSession = existingSession
                existingSession.captureSignedURL(transferURL: transferURL, elementId: elementId,
                                                 captureID: request.captureID, completion: completion)
            } else {
                completion(nil)
            }
            return
            
        case .transferIt:
            break

        case .megaFolder:
            if let existingSession = self.session {
                request.reusedSession = existingSession
                existingSession.captureSignedURL(transferURL: transferURL, elementId: elementId,
                                                 captureID: request.captureID, completion: completion)
            } else {
                completion(nil)
            }
            return

        case .mega:
            break
            
        case .megaFile:
            // unreachable — short-circuited above; keeps the switch exhaustive
            DispatchQueue.main.async { completion(transferURL) }
            return

        case .pixeldrain:
            // Pixeldrain download URL is already direct — no capture needed
            DispatchQueue.main.async { completion(transferURL) }
            return

        case .archiveOrgProfile, .archiveOrgItem:
            // Leaf files never reach captureURL as one of these — the direct-file
            // shortcut above catches them first. A bare profile/item URL landing
            // here means selectFile was called on something that should have
            // gone through fetchFiles instead; nothing to capture.
            DispatchQueue.main.async { completion(nil) }
            return
        }

        let owned = CDPSession()
        request.session = owned
        let needsWARP = TunnelForBlockedHosts.shared.needsTunnel(transferURL)
        if needsWARP {
            guard TunnelForBlockedHosts.shared.beginResolution(for: transferURL) else {
                finishCapture(request, url: nil)
                return
            }
            request.tunnelHeld = true
        }
        queue.async { [weak self, request, owned] in
            guard !request.finished else { return }
            let transport: URL?
            do { transport = try owned.prepareCaptureTransport() }
            catch { transport = nil }
            DispatchQueue.main.async {
                request.startupComplete = true
                guard let self, !request.finished, let transport else {
                    owned.retireCaptureTransport()
                    request.session = nil
                    if let self { self.finishCapture(request, url: nil) }
                    return
                }
                owned.activateCaptureTransport(transport)
                self.session = owned
                owned.captureSignedURL(transferURL: transferURL, elementId: elementId,
                                       captureID: request.captureID, completion: completion)
            }
        }
    }

    func cancel() {
        dispatchPrecondition(condition: .onQueue(.main))
        isCancelled = true
        if let request = activeCapture { finishCapture(request, url: nil) }
        // Listing-session cleanup is separate from fresh capture completion.
        let cancelledSession = session
        session = nil
        // Do not put cancellation behind the listing worker's legacy waits.
        cancelledSession?.retireCaptureTransport()
    }

    // archive.org profile link entry point - a profile expands to a
    // filterable item list, not a flat file list, and uses no CDP session.
    // Goes through ArchiveOrgCatalogue: completion fires with whatever is
    // catalogued, the background worker backfills, onUpdated grows the
    // screen live.
    func fetchArchiveOrgProfileItems(username: String, onUpdated: @escaping ([ArchiveOrgItem]) -> Void, completion: @escaping ([ArchiveOrgItem], String?) -> Void) {
        if ArchiveOrgCatalogue.shared.hasAnyData(for: username) {
            // known profile: cached items at once, worker backfills.
            // forceIdentifierRefresh re-checks the identifier list on every
            // open so items added since the first fetch appear; it only
            // ever adds, never replaces.
            completion(ArchiveOrgCatalogue.shared.currentItems(for: username), nil)
            ArchiveOrgCatalogue.shared.ensureFetching(username: username, forceIdentifierRefresh: true) { items, _ in
                onUpdated(items)
            }
        } else {
            // First-ever open: completion resolves only on a tick with
            // real items or the worker's authoritative `finished` tick -
            // an early empty tick just means "hasn't arrived yet" and must
            // not be reported as "no items found".
            var completedOnce = false
            ArchiveOrgCatalogue.shared.ensureFetching(username: username) { items, finished in
                guard !completedOnce else {
                    onUpdated(items)
                    return
                }
                guard !items.isEmpty || finished else { return }
                completedOnce = true
                completion(items, items.isEmpty ? "no items found for @\(username)" : nil)
            }
        }
    }

    // Refresh button: returns the catalogue immediately, then
    // ensureFetching picks up identifiers added since the last check.
    func forceRefreshArchiveOrgProfile(username: String, completion: @escaping ([ArchiveOrgItem], String?) -> Void) {
        completion(ArchiveOrgCatalogue.shared.currentItems(for: username), nil)
        // a manual refresh checks for identifiers added since the last
        // check, not the frozen list
        ArchiveOrgCatalogue.shared.ensureFetching(username: username, forceIdentifierRefresh: true) { items, _ in
            completion(items, nil)
        }
    }

    // curated "Lists" link entry point - mirrors
    // fetchArchiveOrgProfileItems against a list's members; the compound
    // catalogue key (see keyForList) keeps lists and uploads independent.
    func fetchArchiveOrgListItems(username: String, listID: Int, onUpdated: @escaping ([ArchiveOrgItem]) -> Void, completion: @escaping ([ArchiveOrgItem], String?) -> Void) {
        let key = ArchiveOrgCatalogue.keyForList(username: username, listID: listID)
        if ArchiveOrgCatalogue.shared.hasAnyData(for: key) {
            // same contract as fetchArchiveOrgProfileItems: re-check the
            // member list on every open, merge in additions
            completion(ArchiveOrgCatalogue.shared.currentItems(for: key), nil)
            ArchiveOrgCatalogue.shared.ensureFetchingList(username: username, listID: listID, forceIdentifierRefresh: true) { items, _ in
                onUpdated(items)
            }
        } else {
            // same contract as fetchArchiveOrgProfileItems: resolve only
            // on a real-items tick or the `finished` tick, never on an
            // early empty one.
            var completedOnce = false
            ArchiveOrgCatalogue.shared.ensureFetchingList(username: username, listID: listID) { items, finished in
                guard !completedOnce else {
                    onUpdated(items)
                    return
                }
                guard !items.isEmpty || finished else { return }
                completedOnce = true
                completion(items, items.isEmpty ? "no items found in this list" : nil)
            }
        }
    }

    // Lists refresh button - same contract as forceRefreshArchiveOrgProfile.
    func forceRefreshArchiveOrgList(username: String, listID: Int, completion: @escaping ([ArchiveOrgItem], String?) -> Void) {
        let key = ArchiveOrgCatalogue.keyForList(username: username, listID: listID)
        completion(ArchiveOrgCatalogue.shared.currentItems(for: key), nil)
        // a manual refresh finds members added since the last check
        ArchiveOrgCatalogue.shared.ensureFetchingList(username: username, listID: listID, forceIdentifierRefresh: true) { items, _ in
            completion(items, nil)
        }
    }

    // id-less "all lists" row entry point - fetchAllLists returns every
    // list's members in one request, so no worker; each list's
    // identifiers are seeded into its own catalogue entry. Returns
    // id/name/count summaries for ArchiveBrowser's picker.
    func fetchArchiveOrgAllLists(username: String, completion: @escaping ([(id: Int, name: String, count: Int)]?, String?) -> Void) {
        ArchiveOrgResolver.fetchAllLists(username: username) { lists, errorMessage in
            guard let lists else {
                completion(nil, errorMessage)
                return
            }
            for list in lists {
                ArchiveOrgCatalogue.shared.seedListIdentifiers(username: username, listID: list.id, name: list.name, identifiers: list.identifiers)
            }
            completion(lists.map { (id: $0.id, name: $0.name, count: $0.identifiers.count) }, nil)
            // Backfill every list's facets one at a time, chained:
            // concurrent workers would multiply the load against
            // archive.org that the gentle pacing exists to avoid (see
            // interRequestDelay). Silent and best-effort; screens redraw
            // live via their own listeners.
            Self.backfillAllListsSequentially(username: username, listIDs: lists.map { $0.id })
        }
    }

    // ensureFetchingList per id in turn, advancing on `finished`; an
    // in-flight worker keeps its own listeners (they append), so the
    // chain never steals or duplicates progress.
    private static func backfillAllListsSequentially(username: String, listIDs: [Int], index: Int = 0) {
        guard index < listIDs.count else { return }
        let listID = listIDs[index]
        ArchiveOrgCatalogue.shared.ensureFetchingList(username: username, listID: listID) { _, finished in
            guard finished else { return }
            backfillAllListsSequentially(username: username, listIDs: listIDs, index: index + 1)
        }
    }
}

// ================================================================
//  ArchiveOrgCatalogue - append-only on-disk record of every
//  identifier, facet and file list ever learned per profile/list
// ================================================================

final class ArchiveOrgCatalogue {
    static let shared = ArchiveOrgCatalogue()
    private init() {}

    // WHY: off by default - uncapped per-item failure logging produced
    // hundreds of near-identical lines per run. log() below keeps only
    // worker start/finish and periodic progress summaries.
    static var verboseLogging = false

    private static func log(_ message: @autoclosure () -> String) {
        guard verboseLogging else { return }
        print("[catalogue] \(message())")
    }

    // MARK: - On-disk record

    // Which endpoint supplies the identifier list (Step 1 of runWorker);
    // everything downstream is identical for both. A profile keys on the
    // bare username; a list uses the compound keyForList.
    private enum CatalogueSource {
        case profile(username: String)
        case list(username: String, listID: Int)
    }

    // Compound catalogue key for a curated list, kept out of the
    // username namespace so a profile and its lists never share a file.
    // Internal (not private) so TransferResolver's list entry points use
    // this same derivation.
    static func keyForList(username: String, listID: Int) -> String {
        "list:\(username):\(listID)"
    }

    // Everything ever learned about one item; `files` is nil until the
    // item is opened once (resolved lazily, then persisted).
    struct Entry: Codable {
        var title: String
        var year: String?
        var creator: String?
        var language: String?
        var subject: String?
        var files: [FileEntry]?
        var filesVersion: Int? = nil

        // WHY: Codable mirror of ArchiveFile - making ArchiveFile itself
        // Codable would risk its ~10 construction sites for a need only
        // this cache has.
        struct FileEntry: Codable {
            let name: String
            let size: String
            let transferURL: String
            var isFolder: Bool? = nil
            var stableElementId: String? = nil

            init(_ file: ArchiveFile) {
                name = file.name
                size = file.size
                transferURL = file.transferURL
                isFolder = file.isFolder
                stableElementId = file.elementId
            }

            func toArchiveFile(elementId: String) -> ArchiveFile {
                ArchiveFile(name: name, size: size, elementId: stableElementId ?? elementId, transferURL: transferURL, isFolder: isFolder ?? false)
            }
        }
    }

    // One profile's whole catalogue. `identifierOrder` preserves
    // discovery order (publicdate:desc) since dictionary iteration is
    // unordered and the film list must stay stable across loads.
    struct ProfileCatalogue: Codable {
        var identifierOrder: [String] = []
        var entries: [String: Entry] = [:]
        // set once the full identifier list has been fetched - nil means
        // "fetch the list first", non-nil means "only fill missing entries"
        var knownIdentifierCount: Int?
        // WHY: Optional so catalogue files predating this field decode
        // as nil/"not done" (Codable only defaults Optionals for missing
        // keys). Gates the one-time year repair (runWorker Step 1.5).
        var yearRepairDone: Bool?
        // a list's own display name, nil for an uploads catalogue;
        // Optional so pre-field files decode cleanly
        var displayName: String?
    }

    // MARK: - Disk I/O

    private static var catalogueDir: URL? = {
        guard let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        let appDir = dir.appendingPathComponent("gor", isDirectory: true).appendingPathComponent("archive_org_catalogues", isDirectory: true)
        try? FileManager.default.createDirectory(at: appDir, withIntermediateDirectories: true)
        return appDir
    }()

    private static func catalogueURL(for username: String) -> URL? {
        guard let dir = catalogueDir else { return nil }
        let unsafe = CharacterSet(charactersIn: "/\\:")
        let safeName = username.components(separatedBy: unsafe).joined(separator: "_")
        let fallback = safeName.isEmpty ? String(username.hashValue) : safeName
        return dir.appendingPathComponent("\(fallback).json")
    }

    // session-scoped in-memory copies; every change still writes
    // straight to disk so a quit mid-fetch loses nothing
    private var loaded: [String: ProfileCatalogue] = [:]
    private let stateLock = NSLock()

    private func readFromDisk(_ username: String) -> ProfileCatalogue? {
        guard let url = Self.catalogueURL(for: username),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(ProfileCatalogue.self, from: data) else {
            return nil
        }
        return decoded
    }

    private func writeToDisk(_ username: String, _ catalogue: ProfileCatalogue) {
        guard let url = Self.catalogueURL(for: username),
              let data = try? JSONEncoder().encode(catalogue) else { return }
        try? data.write(to: url, options: .atomic)
    }

    private func catalogue(for username: String) -> ProfileCatalogue {
        stateLock.lock()
        defer { stateLock.unlock() }
        if let existing = loaded[username] { return existing }
        let fromDisk = readFromDisk(username) ?? ProfileCatalogue()
        loaded[username] = fromDisk
        return fromDisk
    }

    // every mutation: read-modify-write under stateLock, then persist
    // immediately per item, so an interrupted fetch keeps what it got
    private func mutate(_ username: String, _ change: (inout ProfileCatalogue) -> Void) {
        stateLock.lock()
        let current = mutateLocked(username, change)
        stateLock.unlock()
        writeToDisk(username, current)
    }

    // mutate for callers already holding stateLock (NSLock is not
    // reentrant); skips locking, caller persists via the returned value
    @discardableResult
    private func mutateLocked(_ username: String, _ change: (inout ProfileCatalogue) -> Void) -> ProfileCatalogue {
        var current = loaded[username] ?? readFromDisk(username) ?? ProfileCatalogue()
        change(&current)
        loaded[username] = current
        return current
    }

    // MARK: - Reading (what ArchiveBrowser calls)

    // known items in discovery order, always instant, never network;
    // call ensureFetching alongside to backfill what's missing
    func currentItems(for username: String) -> [ArchiveOrgItem] {
        let cat = catalogue(for: username)
        return cat.identifierOrder.compactMap { identifier in
            guard let entry = cat.entries[identifier] else { return nil }
            return ArchiveOrgItem(identifier: identifier, title: entry.title, year: entry.year, creator: entry.creator, language: entry.language, subject: entry.subject)
        }
    }

    // distinguishes "brand new, show a loading state" from "known,
    // display the cache immediately"
    func hasAnyData(for username: String) -> Bool {
        !catalogue(for: username).entries.isEmpty
    }

    // a list's own name if known; ArchiveBrowser's title bar uses it to
    // tell a user's lists apart
    func displayName(for key: String) -> String? {
        catalogue(for: key).displayName
    }

    // seeds a list's identifiers + name from fetchAllLists' single
    // response, only when unknown (knownIdentifierCount == nil) - an
    // already-opened list keeps its richer record
    func seedListIdentifiers(username: String, listID: Int, name: String, identifiers: [String]) {
        let key = Self.keyForList(username: username, listID: listID)
        guard catalogue(for: key).knownIdentifierCount == nil else { return }
        mutate(key) { cat in
            for id in identifiers where !cat.identifierOrder.contains(id) {
                cat.identifierOrder.append(id)
            }
            cat.knownIdentifierCount = identifiers.count
            cat.displayName = name
        }
    }

    // (have, total) so ArchiveBrowser can show "812 of 1105 catalogued"
    func progress(for username: String) -> (have: Int, total: Int?) {
        let cat = catalogue(for: username)
        return (cat.entries.count, cat.knownIdentifierCount)
    }

    // cached file list; nil means never opened, needs a live fetch
    func cachedFiles(identifier: String, username: String) -> [ArchiveFile]? {
        guard let entry = catalogue(for: username).entries[identifier], entry.filesVersion == 2 else { return nil }
        return entry.files?.map { $0.toArchiveFile(elementId: identifier) }
    }

    // fetches and permanently caches one item's file list; once written,
    // that identifier's /metadata endpoint is never hit again
    func resolveFiles(identifier: String, username: String, completion: @escaping ([ArchiveFile], String?) -> Void) {
        if let cached = cachedFiles(identifier: identifier, username: username) {
            completion(cached, nil)
            return
        }
        ArchiveOrgResolver.resolveItem(identifier: identifier) { [weak self] files, error in
            guard let self else { return }
            if !files.isEmpty {
                self.mutate(username) { cat in
                    var entry = cat.entries[identifier] ?? Entry(title: identifier, year: nil, creator: nil, language: nil, subject: nil, files: nil)
                    entry.files = files.map { Entry.FileEntry($0) }
                    entry.filesVersion = 2
                    cat.entries[identifier] = entry
                    if !cat.identifierOrder.contains(identifier) { cat.identifierOrder.append(identifier) }
                }
            }
            completion(files, error)
        }
    }

    // MARK: - Background fetch worker

    // one worker per key - a refresh during a backfill joins the running
    // worker instead of competing with it
    private var activeWorkers: Set<String> = []
    // WHY: listeners are a list (every ensureFetching call registers its
    // own) and carry a `finished` flag true only on the worker's last
    // notification - an empty mid-run tick means "not arrived yet", and
    // only finished+empty may be reported as "no items found".
    private var progressListeners: [String: [([ArchiveOrgItem], Bool) -> Void]] = [:]
    // WHY: strictly one request at a time with a real pause - concurrent
    // /metadata requests got this machine's IP connection-refused by
    // archive.org. A slow fill that completes beats a fast blocked one.
    private static let interRequestDelay: TimeInterval = 0.6

    // call on profile open or refresh; safe while a worker runs (the
    // listener appends). onProgress fires on main per newly-learned item.
    func ensureFetching(username: String, forceIdentifierRefresh: Bool = false, onProgress: @escaping ([ArchiveOrgItem], Bool) -> Void) {
        startWorkerIfNeeded(key: username, source: .profile(username: username), forceIdentifierRefresh: forceIdentifierRefresh, onProgress: onProgress)
    }

    // ensureFetching for a curated list; separate name so the call site
    // states plainly which endpoint kind is meant
    func ensureFetchingList(username: String, listID: Int, forceIdentifierRefresh: Bool = false, onProgress: @escaping ([ArchiveOrgItem], Bool) -> Void) {
        let key = Self.keyForList(username: username, listID: listID)
        startWorkerIfNeeded(key: key, source: .list(username: username, listID: listID), forceIdentifierRefresh: forceIdentifierRefresh, onProgress: onProgress)
    }

    private func startWorkerIfNeeded(key: String, source: CatalogueSource, forceIdentifierRefresh: Bool = false, onProgress: @escaping ([ArchiveOrgItem], Bool) -> Void) {
        stateLock.lock()
        progressListeners[key, default: []].append(onProgress)
        let alreadyRunning = activeWorkers.contains(key)
        if !alreadyRunning { activeWorkers.insert(key) }
        // WHY: forceIdentifierRefresh clears knownIdentifierCount under
        // stateLock so Step 1 re-fetches and merges the identifier list
        // (Step 1 only ever appends) - a set count is correct for the
        // silent worker but wrong for an explicit "check for new items".
        var catalogueAfterClear: ProfileCatalogue?
        if forceIdentifierRefresh {
            catalogueAfterClear = mutateLocked(key) { cat in cat.knownIdentifierCount = nil }
        }
        stateLock.unlock()
        if let catalogueAfterClear { writeToDisk(key, catalogueAfterClear) }
        guard !alreadyRunning else { return }

        Self.log("worker started for \(key)")
        let workerQueue = DispatchQueue(label: "archive.org.catalogue.\(key)")
        workerQueue.async { [weak self] in
            self?.runWorker(key: key, source: source)
        }
    }

    // notifies every listener for the key on main. `finished` is true
    // only for the worker's very last notification, fired after the
    // listener list is cleared (via progressListenersPendingFinish).
    private func notifyProgress(key: String, finished: Bool = false) {
        stateLock.lock()
        let listeners = finished ? (progressListenersPendingFinish[key] ?? []) : (progressListeners[key] ?? [])
        if finished { progressListenersPendingFinish[key] = nil }
        stateLock.unlock()
        guard !listeners.isEmpty else { return }
        let items = currentItems(for: key)
        DispatchQueue.main.async {
            listeners.forEach { $0(items, finished) }
        }
    }
    // listener snapshot taken before runWorker's defer clears the list,
    // so the final finished notification still reaches them
    private var progressListenersPendingFinish: [String: [([ArchiveOrgItem], Bool) -> Void]] = [:]

    private func runWorker(key: String, source: CatalogueSource) {
        defer {
            stateLock.lock()
            activeWorkers.remove(key)
            // listeners clear at finish; screens re-register on their
            // next ensureFetching. Snapshotted first so the finished
            // notification still reaches them.
            progressListenersPendingFinish[key] = progressListeners[key] ?? []
            progressListeners[key] = nil
            stateLock.unlock()
            Self.log("worker finished for \(key)")
            // the ONLY notification callers may treat as authoritative
            // for "truly nothing here"; every mid-run tick fires with
            // finished: false
            notifyProgress(key: key, finished: true)
        }
        // WHY: guarantees at least one notification on every path - an
        // early return with no callback would leave a first-open screen
        // stuck on "opening..." forever.
        defer { notifyProgress(key: key) }

        // Step 1: the full identifier list, fetched once per catalogue
        // (cheap; not the endpoint that needed the gentle pacing).
        let knownCount = catalogue(for: key).knownIdentifierCount
        let identifiers: [String]
        if knownCount != nil {
            identifiers = catalogue(for: key).identifierOrder
        } else {
            let sem = DispatchSemaphore(value: 0)
            var fetched: [String] = []
            var fetchedDisplayName: String? = nil
            switch source {
            case .profile(let username):
                ArchiveOrgResolver.fetchUploaderIdentifiersPublic(username: username) { ids, _ in
                    fetched = ids ?? []
                    sem.signal()
                }
            case .list(let username, let listID):
                ArchiveOrgResolver.fetchListMembers(username: username, listID: listID) { ids, listName, _ in
                    fetched = ids ?? []
                    fetchedDisplayName = listName
                    sem.signal()
                }
            }
            sem.wait()
            guard !fetched.isEmpty else { return }
            // WHY: merge `fetched` into identifierOrder (append-only) and
            // read back the merged list + count - a force-refresh must
            // never replace what is already tracked.
            mutate(key) { cat in
                for id in fetched where !cat.identifierOrder.contains(id) {
                    cat.identifierOrder.append(id)
                }
                cat.knownIdentifierCount = cat.identifierOrder.count
                if let fetchedDisplayName { cat.displayName = fetchedDisplayName }
            }
            identifiers = catalogue(for: key).identifierOrder
        }

        // Step 1.5: one-time repair (yearRepairDone) re-deriving year from
        // `date` for entries catalogued before year was read correctly;
        // everything else already known stays untouched.
        if catalogue(for: key).yearRepairDone != true {
            let toRepair = identifiers.filter { catalogue(for: key).entries[$0] != nil }
            if !toRepair.isEmpty {
                Self.log("worker: one-time year repair for \(toRepair.count) already-catalogued identifiers for \(key)")
                for identifier in toRepair {
                    let sem = DispatchSemaphore(value: 0)
                    ArchiveOrgResolver.fetchOneItemFacet(identifier: identifier) { [weak self] freshEntry in
                        guard let self else { sem.signal(); return }
                        if let year = freshEntry?.year {
                            self.mutate(key) { cat in
                                cat.entries[identifier]?.year = year
                            }
                        }
                        sem.signal()
                    }
                    sem.wait()
                    Thread.sleep(forTimeInterval: Self.interRequestDelay)
                }
            }
            mutate(key) { cat in cat.yearRepairDone = true }
            notifyProgress(key: key)
        }

        // Step 2: facets for identifiers without any - already-catalogued
        // ones are skipped (append-only, never re-fetch).
        let missing = identifiers.filter { catalogue(for: key).entries[$0] == nil }
        // WHY: cached facets can still lack file links; an empty facet
        // pass must continue to the independent file backfill below.
        Self.log("worker: \(missing.count) of \(identifiers.count) identifiers need facets for \(key)")

        var completedThisRun = 0
        for identifier in missing {
            let sem = DispatchSemaphore(value: 0)
            ArchiveOrgResolver.fetchOneItemFacet(identifier: identifier) { [weak self] entry in
                guard let self else { sem.signal(); return }
                if let entry {
                    self.mutate(key) { cat in
                        cat.entries[identifier] = entry
                        if !cat.identifierOrder.contains(identifier) { cat.identifierOrder.append(identifier) }
                    }
                    completedThisRun += 1
                    if completedThisRun % 25 == 0 {
                        Self.log("worker: \(key) progress \(completedThisRun)/\(missing.count) this run")
                    }
                    self.notifyProgress(key: key)
                }
                sem.signal()
            }
            sem.wait()
            Thread.sleep(forTimeInterval: Self.interRequestDelay)
        }

        // Step 3: file links for identifiers without them, same gentle
        // pace - once done, opening a film needs no network request.
        let missingFiles = identifiers.filter { catalogue(for: key).entries[$0]?.files == nil }
        guard !missingFiles.isEmpty else { return }
        Self.log("worker: \(missingFiles.count) of \(identifiers.count) identifiers need files for \(key)")

        var filesCompletedThisRun = 0
        for identifier in missingFiles {
            let sem = DispatchSemaphore(value: 0)
            ArchiveOrgResolver.resolveItem(identifier: identifier) { [weak self] files, _ in
                guard let self else { sem.signal(); return }
                if !files.isEmpty {
                    self.mutate(key) { cat in
                        var entry = cat.entries[identifier] ?? Entry(title: identifier, year: nil, creator: nil, language: nil, subject: nil, files: nil)
                        entry.files = files.map { Entry.FileEntry($0) }
                        cat.entries[identifier] = entry
                        if !cat.identifierOrder.contains(identifier) { cat.identifierOrder.append(identifier) }
                    }
                    filesCompletedThisRun += 1
                    if filesCompletedThisRun % 25 == 0 {
                        Self.log("worker: \(key) files progress \(filesCompletedThisRun)/\(missingFiles.count) this run")
                    }
                }
                sem.signal()
            }
            sem.wait()
            Thread.sleep(forTimeInterval: Self.interRequestDelay)
        }
    }
}

// ================================================================
//  ArchiveOrgResolver - plain HTTPS + JSON fetches against
//  archive.org (no CDP); callbacks arrive on URLSession's queue
// ================================================================

enum ArchiveOrgResolver {
    // verbose fetch logging (URLs, sizes, capped samples); single flag
    // so it is one line to silence again
    static var verboseLogging = true

    // caps per-line log dumps so a 1105-item profile doesn't flood the console
    private static let logSampleLimit = 200

    private static func log(_ message: @autoclosure () -> String) {
        guard verboseLogging else { return }
        print("[archive.org] \(message())")
    }

    // generous: a slow response must surface as a result, not a false
    // "no files found"
    private static let requestTimeout: TimeInterval = 25

    // WHY: .urlPathAllowed leaves "()" and "&" unescaped but archive.org's
    // own links encode them - alphanumerics plus safe punctuation only.
    private static let filenamePathAllowed: CharacterSet = {
        var set = CharacterSet.alphanumerics
        set.insert(charactersIn: "-._~/")
        return set
    }()

    private static func makeRequest(_ url: URL) -> URLRequest {
        var req = URLRequest(url: url, timeoutInterval: requestTimeout)
        req.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7)", forHTTPHeaderField: "User-Agent")
        // WHY: without Accept: application/json the lists endpoint
        // returns a differently-shaped body that fails to parse; matching
        // real browser behavior on every request is harmless.
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        return req
    }

    // single-item facet fetch for the catalogue worker. nil means
    // genuine failure (leave uncached, retry later), distinct from a
    // valid Entry whose facets are all nil.
    static func fetchOneItemFacet(identifier: String, completion: @escaping (ArchiveOrgCatalogue.Entry?) -> Void) {
        guard let url = URL(string: "https://archive.org/metadata/\(identifier)") else {
            completion(nil)
            return
        }
        URLSession.shared.dataTask(with: makeRequest(url)) { data, _, error in
            if let error {
                log("catalogue facet: /metadata/\(identifier) failed — \(error.localizedDescription)")
                completion(nil)
                return
            }
            guard let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let metadata = json["metadata"] as? [String: Any] else {
                log("catalogue facet: /metadata/\(identifier) returned unparseable data (\(data?.count ?? 0) bytes)")
                completion(nil)
                return
            }
            let title = (metadata["title"] as? String)?.trimmingCharacters(in: .whitespaces)
            completion(ArchiveOrgCatalogue.Entry(
                title: (title?.isEmpty == false ? title : nil) ?? identifier,
                // WHY: /metadata has no "year" key; the "date" field
                // (bare year or ISO timestamp) is what the search index's
                // Year facet derives from.
                year: yearFromDateField(metadata["date"]),
                creator: firstFacetValue(metadata["creator"]),
                language: firstFacetValue(metadata["language"]),
                subject: firstFacetValue(metadata["subject"]),
                files: nil
            ))
        }.resume()
    }

    // 4-digit year from the "date" field's leading digits, either shape
    private static func yearFromDateField(_ raw: Any?) -> String? {
        guard let dateValue = firstFacetValue(raw) else { return nil }
        let leadingDigits = dateValue.prefix(while: { $0.isNumber })
        return leadingDigits.count == 4 ? String(leadingDigits) : nil
    }


    // facet fields arrive as string, array, number, or missing;
    // normalize to first value or nil, converting non-strings rather
    // than dropping them
    private static func firstFacetValue(_ raw: Any?) -> String? {
        if let s = raw as? String {
            let trimmed = s.trimmingCharacters(in: .whitespaces)
            return trimmed.isEmpty ? nil : trimmed
        }
        if let arr = raw as? [Any] {
            for element in arr {
                if let v = firstFacetValue(element) { return v }
            }
            return nil
        }
        if let n = raw as? NSNumber {
            return n.stringValue
        }
        return nil
    }

    // WHY: this is the exact request archive.org's own /details/@user
    // page makes (page_production), verified against the real response
    // shape; the documented alternatives return wrong or empty data.
    // Identifiers at .uploads.hits.hits[].fields.identifier, count at
    // .uploads.hits.total. No uid/cookies needed.
    private static let maxProfilePages = 50
    private static let profilePageSize = 100

    // identifier pagination for the catalogue worker
    static func fetchUploaderIdentifiersPublic(username: String, completion: @escaping ([String]?, String?) -> Void) {
        fetchUploaderIdentifiers(username: username, completion: completion)
    }

    // members of one curated list. GET /services/users/@<user>/lists/<id>
    // returns {"success", "value": [{list_name, id, members:
    // [{identifier...]}]} for EVERY list - the match is picked by id, the
    // path does not filter server-side. Public lists need no login.
    // Returns identifiers + list_name (the title bar needs it).
    // every list at once (id-less path): "value" is the array of all
    // lists, each with id/list_name/members; ArchiveBrowser's picker uses
    // the summaries without a second round trip.
    static func fetchAllLists(username: String, completion: @escaping ([(id: Int, name: String, identifiers: [String])]?, String?) -> Void) {
        guard let url = URL(string: "https://archive.org/services/users/@\(username)/lists") else {
            completion(nil, "bad lists URL for @\(username)")
            return
        }
        log("lists: fetching @\(username)/lists — \(url.absoluteString)")
        URLSession.shared.dataTask(with: makeRequest(url)) { data, _, error in
            if let error {
                log("lists: @\(username)/lists network error — \(error.localizedDescription)")
                completion(nil, "archive.org lists lookup failed: \(error.localizedDescription)")
                return
            }
            guard let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  json["success"] as? Bool == true else {
                let rawBody = data.flatMap { String(data: $0, encoding: .utf8) } ?? "<non-UTF8 data>"
                log("lists: @\(username)/lists returned unparseable/unsuccessful data (\(data?.count ?? 0) bytes): \(rawBody)")
                completion(nil, "archive.org lists lookup returned bad data for @\(username)")
                return
            }
            // same dual-shape tolerance as fetchListMembers (see below)
            let lists: [[String: Any]]
            if let asArray = json["value"] as? [[String: Any]] {
                lists = asArray
            } else if let asObject = json["value"] as? [String: Any] {
                lists = [asObject]
            } else {
                log("lists: @\(username)/lists — \"value\" was neither an array nor an object")
                completion(nil, "archive.org lists lookup returned an unexpected shape for @\(username)")
                return
            }
            let results: [(id: Int, name: String, identifiers: [String])] = lists.compactMap { list in
                guard let id = list["id"] as? Int else { return nil }
                let name = (list["list_name"] as? String)?.trimmingCharacters(in: .whitespaces)
                let members = list["members"] as? [[String: Any]] ?? []
                let identifiers = members.compactMap { $0["identifier"] as? String }
                return (id: id, name: (name?.isEmpty == false ? name! : "list \(id)"), identifiers: identifiers)
            }
            log("lists: @\(username)/lists — \(results.count) list(s): \(results.map { "\($0.name) (\($0.identifiers.count))" }.joined(separator: ", "))")
            guard !results.isEmpty else {
                completion([], nil)
                return
            }
            completion(results, nil)
        }.resume()
    }

    static func fetchListMembers(username: String, listID: Int, completion: @escaping ([String]?, String?, String?) -> Void) {
        guard let url = URL(string: "https://archive.org/services/users/@\(username)/lists/\(listID)") else {
            completion(nil, nil, "bad list URL for @\(username)/lists/\(listID)")
            return
        }
        log("list: fetching @\(username)/lists/\(listID) — \(url.absoluteString)")
        URLSession.shared.dataTask(with: makeRequest(url)) { data, _, error in
            if let error {
                log("list: @\(username)/lists/\(listID) network error — \(error.localizedDescription)")
                completion(nil, nil, "archive.org list lookup failed: \(error.localizedDescription)")
                return
            }
            guard let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  json["success"] as? Bool == true else {
                let rawBody = data.flatMap { String(data: $0, encoding: .utf8) } ?? "<non-UTF8 data>"
                log("list: @\(username)/lists/\(listID) returned unparseable/unsuccessful data (\(data?.count ?? 0) bytes): \(rawBody)")
                completion(nil, nil, "archive.org list lookup returned bad data for @\(username)/lists/\(listID)")
                return
            }
            // WHY: "value" is a bare object when an id is in the path,
            // an array otherwise - accept both; the shape is not
            // predictable from the request alone.
            let lists: [[String: Any]]
            if let asArray = json["value"] as? [[String: Any]] {
                lists = asArray
            } else if let asObject = json["value"] as? [String: Any] {
                lists = [asObject]
            } else {
                log("list: @\(username)/lists/\(listID) — \"value\" was neither an array nor an object")
                completion(nil, nil, "archive.org list lookup returned an unexpected shape for @\(username)/lists/\(listID)")
                return
            }
            guard let matchingList = lists.first(where: { ($0["id"] as? Int) == listID }) else {
                completion(nil, nil, "list \(listID) not found for @\(username) (private, deleted, or wrong id)")
                return
            }
            let members = matchingList["members"] as? [[String: Any]] ?? []
            let identifiers = members.compactMap { $0["identifier"] as? String }
            let listName = (matchingList["list_name"] as? String)?.trimmingCharacters(in: .whitespaces)
            log("list: @\(username)/lists/\(listID) — \(identifiers.count) member(s), name=\(listName ?? "nil")")
            completion(identifiers, listName?.isEmpty == false ? listName : nil, nil)
        }.resume()
    }

    private static func fetchUploaderIdentifiers(username: String, completion: @escaping ([String]?, String?) -> Void) {
        var identifiers: [String] = []
        var seenIdentifiers = Set<String>()

        func fetchPage(_ page: Int) {
            guard page <= maxProfilePages else {
                log("identifiers: hit maxProfilePages (\(maxProfilePages)) for @\(username), stopping with \(identifiers.count) collected")
                completion(identifiers, nil)  // not an error — just stop paging further
                return
            }
            var comps = URLComponents(string: "https://archive.org/services/search/beta/page_production/")!
            comps.queryItems = [
                URLQueryItem(name: "page_type", value: "account_details"),
                URLQueryItem(name: "page_target", value: "@\(username)"),
                URLQueryItem(name: "page_elements", value: "[\"uploads\"]"),
                URLQueryItem(name: "hits_per_page", value: "\(profilePageSize)"),
                URLQueryItem(name: "page", value: "\(page)"),
                URLQueryItem(name: "sort", value: "publicdate:desc"),
                URLQueryItem(name: "aggregations", value: "false"),
            ]
            guard let url = comps.url else {
                completion(identifiers.isEmpty ? nil : identifiers, "bad profile URL for @\(username)")
                return
            }
            log("identifiers: fetching page \(page) — \(url.absoluteString)")

            URLSession.shared.dataTask(with: makeRequest(url)) { data, response, error in
                if let error {
                    log("identifiers: page \(page) network error — \(error.localizedDescription)")
                    completion(identifiers.isEmpty ? nil : identifiers, "archive.org profile lookup failed: \(error.localizedDescription)")
                    return
                }
                log("identifiers: page \(page) response — \(data?.count ?? 0) bytes")
                let parsedJSON = data.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
                guard let json = parsedJSON,
                      let responseObj = json["response"] as? [String: Any],
                      let body = responseObj["body"] as? [String: Any],
                      let pageElements = body["page_elements"] as? [String: Any],
                      let uploads = pageElements["uploads"] as? [String: Any],
                      let hitsWrapper = uploads["hits"] as? [String: Any],
                      let hits = hitsWrapper["hits"] as? [[String: Any]] else {
                    // separate chain steps so the log can name exactly
                    // which level of the response path broke
                    let responseObj = parsedJSON?["response"] as? [String: Any]
                    let body = responseObj?["body"] as? [String: Any]
                    log("identifiers: page \(page) — path broke at: response=\(parsedJSON != nil) → response.body=\(responseObj?["body"] != nil) → body.keys=\(body?.keys.sorted() ?? [])")
                    completion(identifiers.isEmpty ? nil : identifiers, "archive.org profile lookup returned bad data for @\(username)")
                    return
                }

                if hits.isEmpty {
                    log("identifiers: page \(page) returned 0 hits — treating as end of list, total collected = \(identifiers.count)")
                    completion(identifiers, nil)
                    return
                }

                var duplicatesThisPage = 0
                for hit in hits {
                    guard let fields = hit["fields"] as? [String: Any],
                          let id = fields["identifier"] as? String else { continue }
                    if seenIdentifiers.insert(id).inserted {
                        identifiers.append(id)
                    } else {
                        duplicatesThisPage += 1
                    }
                }
                let total = hitsWrapper["total"] as? Int
                log("identifiers: page \(page) — \(hits.count) hits, \(duplicatesThisPage) already seen, running total \(identifiers.count) of reported \(total.map(String.init) ?? "?")")
                if page == 1 {
                    log("identifiers: first page sample (up to \(logSampleLimit)) — \(identifiers.prefix(logSampleLimit).joined(separator: ", "))")
                }

                // stop at `total` or on a short page; one more page
                // would return empty anyway
                let reachedTotal = total.map { identifiers.count >= $0 } ?? false
                if reachedTotal || hits.count < profilePageSize {
                    log("identifiers: done for @\(username) — \(identifiers.count) collected (reachedTotal=\(reachedTotal), lastPageShort=\(hits.count < profilePageSize))")
                    completion(identifiers, nil)
                } else {
                    fetchPage(page + 1)
                }
            }.resume()
        }

        fetchPage(1)
    }

    // MARK: - Item → files

    // a bare "/download/<id>" link: same per-item metadata lookup,
    // entered directly
    static func resolveItem(identifier: String, completion: @escaping ([ArchiveFile], String?) -> Void) {
        fetchItemFiles(identifier: identifier) { files, error in
            let message: String? = files.isEmpty ? (error ?? "no video files found in \(identifier)") : nil
            completion(files, message)
        }
    }

    // WHY: the "format" field, not the extension, reliably tells video
    // from the thumbnails/xml/torrent files every item carries.
    private static let videoFormats: Set<String> = [
        "matroska", "mpeg4", "h.264", "h.264 iiv", "h.264 hd", "512kb mpeg4",
        "ogg video", "webm", "mpeg2", "quicktime", "flash video",
    ]

    // one /metadata call to the item's video files; mkv preferred, all
    // distinct videos kept, deduped by name stem
    private static func fetchItemFiles(identifier: String, completion: @escaping ([ArchiveFile], String?) -> Void) {
        guard let url = URL(string: "https://archive.org/metadata/\(identifier)") else {
            completion([], "bad metadata URL for \(identifier)")
            return
        }

        URLSession.shared.dataTask(with: makeRequest(url)) { data, response, error in
            if let error {
                completion([], "archive.org metadata failed for \(identifier): \(error.localizedDescription)")
                return
            }
            guard let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                completion([], "archive.org metadata returned bad data for \(identifier)")
                return
            }
            guard let files = json["files"] as? [[String: Any]] else {
                completion([], nil)
                return
            }

            let metadata = json["metadata"] as? [String: Any]
            let itemTitle = (metadata?["title"] as? String)?.trimmingCharacters(in: .whitespaces)

            // WHY: every video file is kept with its size - the user
            // picks the smaller one on a slow connection, which a silent
            // per-stem collapse would defeat.
            var videoEntries: [(name: String, ext: String, sizeBytes: Int64)] = []
            var containers: [ArchiveFile] = []
            for file in files {
                guard let name = file["name"] as? String else { continue }
                if ["zip", "rar"].contains((name as NSString).pathExtension.lowercased()),
                   let route = ArchiveContainerBrowser.route(identifier: identifier, archive: name, prefix: "") {
                    containers.append(ArchiveFile(name: name, size: "", elementId: identifier + "|" + name,
                                                 transferURL: route, isFolder: true))
                    continue
                }
                guard let format = (file["format"] as? String)?.lowercased(),
                      videoFormats.contains(format) else { continue }
                let ext = (name as NSString).pathExtension.lowercased()
                guard ArchiveConfig.videoExtensions.contains(ext) else { continue }
                let sizeBytes = Int64(file["size"] as? String ?? "") ?? 0
                videoEntries.append((name, ext, sizeBytes))
            }

            // mkv first, largest first within a format
            videoEntries.sort { a, b in
                if (a.ext == "mkv") != (b.ext == "mkv") { return a.ext == "mkv" }
                return a.sizeBytes > b.sizeBytes
            }

            let archiveFiles: [ArchiveFile] = videoEntries.map { entry in
                let encodedName = entry.name.addingPercentEncoding(withAllowedCharacters: filenamePathAllowed) ?? entry.name
                let downloadURL = "https://archive.org/download/\(identifier)/\(encodedName)"
                let sizeStr = entry.sizeBytes > 0 ? ByteCountFormatter.string(fromByteCount: entry.sizeBytes, countStyle: .file) : ""
                // single-file items show the item title; multi-file items
                // keep each file's name so versions stay distinguishable.
                // Long names shorten in the middle - the extension must
                // stay visible ("is this the mkv or the mp4").
                let displayName = truncatedFilename((videoEntries.count == 1 ? itemTitle : nil) ?? entry.name)
                return ArchiveFile(name: displayName, size: sizeStr, elementId: identifier, transferURL: downloadURL, isFolder: false)
            }
            completion(containers.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending } + archiveFiles, nil)
        }.resume()
    }

    // shortens to maxLength, always keeping the extension visible
    private static func truncatedFilename(_ name: String, maxLength: Int = 42) -> String {
        guard name.count > maxLength else { return name }
        let ext = (name as NSString).pathExtension
        guard !ext.isEmpty else {
            // no recognizable extension: plain end cut with ellipsis
            return String(name.prefix(maxLength - 1)) + "…"
        }
        let reserved = ext.count + 2
        let prefixLength = max(1, maxLength - reserved)
        let stem = String(name.dropLast(ext.count + 1))  // drop ".ext"
        return String(stem.prefix(prefixLength)) + "…." + ext
    }
}


// Archive.org's existing music bridge uses view_archive for RAR and canonical
// /download/item/container/member links. Reuse that service contract, not its
// separate music IPC protocol. No local extraction, shell command or disk path.
private enum ArchiveContainerBrowser {
    struct Route: Codable { let identifier: String; let archive: String; let prefix: String }
    struct Member { let path: String; let url: String; let size: String }
    private static let scheme = "gor-archive-container:"
    private static let lock = NSLock()
    private static var listings: [String: [Member]] = [:]
    private static let maxListingBytes = 8 * 1024 * 1024

    static func safePath(_ path: String, allowEmpty: Bool = false) -> Bool {
        if path.isEmpty { return allowEmpty }
        guard !path.hasPrefix("/"), !path.contains("\\"), !path.contains(":"),
              !path.unicodeScalars.contains(where: { $0.value < 32 || $0.value == 127 }) else { return false }
        return path.split(separator: "/", omittingEmptySubsequences: false).allSatisfy { !$0.isEmpty && $0 != "." && $0 != ".." }
    }
    static func route(identifier: String, archive: String, prefix: String) -> String? {
        guard safePath(identifier), !identifier.contains("/"), safePath(archive), safePath(prefix, allowEmpty: true),
              ["zip", "rar"].contains((archive as NSString).pathExtension.lowercased()) else { return nil }
        guard let data = try? JSONEncoder().encode(Route(identifier: identifier, archive: archive, prefix: prefix)) else { return nil }
        return scheme + data.base64EncodedString()
    }
    private static func decode(_ raw: String) -> Route? {
        guard raw.hasPrefix(scheme), let data = Data(base64Encoded: String(raw.dropFirst(scheme.count))),
              let value = try? JSONDecoder().decode(Route.self, from: data),
              route(identifier: value.identifier, archive: value.archive, prefix: value.prefix) != nil else { return nil }
        return value
    }
    private static func entityDecode(_ text: String) -> String {
        var result = text.replacingOccurrences(of: "&amp;", with: "&").replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'").replacingOccurrences(of: "&lt;", with: "<").replacingOccurrences(of: "&gt;", with: ">")
        if let regex = try? NSRegularExpression(pattern: "&#(x[0-9a-fA-F]+|[0-9]+);") {
            for match in regex.matches(in: result, range: NSRange(result.startIndex..., in: result)).reversed() {
                guard let range = Range(match.range(at: 1), in: result), let full = Range(match.range, in: result) else { continue }
                let value = String(result[range]); let number = value.hasPrefix("x") ? UInt32(value.dropFirst(), radix: 16) : UInt32(value)
                if let number, let scalar = UnicodeScalar(number) { result.replaceSubrange(full, with: String(scalar)) }
            }
        }
        return result
    }
    static func parse(_ html: String, route: Route) -> [Member] {
        guard let regex = try? NSRegularExpression(pattern: "href\\s*=\\s*[\"']([^\"']+)[\"']", options: [.caseInsensitive]) else { return [] }
        let expected = "/download/" + route.identifier + "/" + route.archive + "/"
        var members: [Member] = []; var seen = Set<String>()
        for match in regex.matches(in: html, range: NSRange(html.startIndex..., in: html)) {
            guard let range = Range(match.range(at: 1), in: html) else { continue }
            let raw = entityDecode(String(html[range])); let absolute = raw.hasPrefix("//") ? "https:" + raw : raw
            guard let url = URL(string: absolute), url.scheme == "https", url.host?.lowercased() == "archive.org",
                  url.user == nil, url.password == nil, url.port == nil, url.query == nil, url.fragment == nil,
                  let encodedPath = URLComponents(url: url, resolvingAgainstBaseURL: false)?.percentEncodedPath,
                  let decoded = encodedPath.removingPercentEncoding, decoded.hasPrefix(expected) else { continue }
            let path = String(decoded.dropFirst(expected.count))
            guard safePath(path), ArchiveConfig.videoExtensions.contains((path as NSString).pathExtension.lowercased()), seen.insert(path).inserted else { continue }
            members.append(Member(path: path, url: url.absoluteString, size: ""))
        }
        return members
    }
    private static func rows(_ members: [Member], route value: Route) -> [ArchiveFile] {
        let prefix = value.prefix.isEmpty ? "" : value.prefix + "/"
        var folders = Set<String>(); var files: [ArchiveFile] = []
        for member in members where member.path.hasPrefix(prefix) {
            let remainder = String(member.path.dropFirst(prefix.count)); let components = remainder.split(separator: "/")
            if components.count > 1 { folders.insert(String(components[0])) }
            else if !remainder.isEmpty {
                files.append(ArchiveFile(name: remainder, size: member.size, elementId: value.identifier + "|" + value.archive + "|" + member.path,
                                         transferURL: member.url, isFolder: false))
            }
        }
        let directoryRows = folders.sorted().compactMap { name -> ArchiveFile? in
            guard let next = route(identifier: value.identifier, archive: value.archive, prefix: prefix + name) else { return nil }
            return ArchiveFile(name: name, size: "", elementId: value.identifier + "|" + value.archive + "|" + prefix + name, transferURL: next, isFolder: true)
        }
        return directoryRows + files.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
    // Bound bytes while receiving, not after a giant response is in memory.
    private final class LimitedFetch: NSObject, URLSessionDataDelegate {
        let limit: Int; let completion: (Data?, URLResponse?, Error?) -> Void
        var bytes = Data(); var response: URLResponse?; var session: URLSession?
        init(limit: Int, completion: @escaping (Data?, URLResponse?, Error?) -> Void) { self.limit = limit; self.completion = completion }
        func start(_ request: URLRequest) {
            let config = URLSessionConfiguration.ephemeral; config.timeoutIntervalForRequest = request.timeoutInterval
            config.timeoutIntervalForResource = 45
            session = URLSession(configuration: config, delegate: self, delegateQueue: nil)
            session?.dataTask(with: request).resume()
        }
        func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse,
                        completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
            self.response = response
            guard let url = response.url, url.scheme == "https", let host = url.host?.lowercased(),
                  host == "archive.org" || host.hasSuffix(".us.archive.org"),
                  response.expectedContentLength <= Int64(limit) else { completionHandler(.cancel); return }
            completionHandler(.allow)
        }
        func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
            guard data.count <= limit - bytes.count else { dataTask.cancel(); return }
            bytes.append(data)
        }
        func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
            completion(error == nil ? bytes : nil, response, error)
            session.finishTasksAndInvalidate(); self.session = nil
        }
        func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
            guard let url = request.url, url.scheme == "https", let host = url.host?.lowercased(),
                  host == "archive.org" || host.hasSuffix(".us.archive.org") else { completionHandler(nil); return }
            completionHandler(request)
        }
    }
    private static func fetchLimited(_ request: URLRequest, limit: Int,
                                     completion: @escaping (Data?, URLResponse?, Error?) -> Void) {
        LimitedFetch(limit: limit, completion: completion).start(request)
    }
    static func resolve(_ raw: String, completion: @escaping ([ArchiveFile], String?) -> Void) {
        guard let value = decode(raw) else { completion([], "invalid archive folder path"); return }
        let key = value.identifier + "\n" + value.archive
        lock.lock(); let cached = listings[key]; lock.unlock()
        if let cached { completion(rows(cached, route: value), nil); return }
        guard let id = value.identifier.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let metadataURL = URL(string: "https://archive.org/metadata/" + id) else { completion([], "invalid archive item"); return }
        fetchLimited(URLRequest(url: metadataURL, timeoutInterval: 25), limit: 2 * 1024 * 1024) { data, response, error in
            guard error == nil, let response = response as? HTTPURLResponse, response.statusCode == 200,
                  let data, let meta = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let server = meta["server"] as? String, server.hasSuffix(".us.archive.org"),
                  !server.contains("/"), !server.contains(":"),
                  let directory = meta["dir"] as? String, directory.hasPrefix("/"),
                  directory.hasSuffix("/items/" + value.identifier), !directory.contains(".."), !directory.contains("?") else {
                completion([], "archive metadata unavailable: " + (error?.localizedDescription ?? "bad response")); return
            }
            var components = URLComponents(); components.scheme = "https"; components.host = server; components.path = "/view_archive.php"
            components.queryItems = [URLQueryItem(name: "archive", value: directory + "/" + value.archive)]
            guard let listingURL = components.url else { completion([], "invalid archive listing URL"); return }
            var request = URLRequest(url: listingURL, timeoutInterval: 30); request.setValue("text/html", forHTTPHeaderField: "Accept")
            fetchLimited(request, limit: maxListingBytes) { data, response, error in
                guard error == nil, let response = response as? HTTPURLResponse, response.statusCode == 200,
                      let data, data.count <= maxListingBytes, let html = String(data: data, encoding: .utf8) else {
                    completion([], "couldn't open archive: " + (error?.localizedDescription ?? "unsupported, encrypted or unavailable listing")); return
                }
                let members = parse(html, route: value)
                guard !members.isEmpty else { completion([], "no playable videos in archive, or archive listing is unsupported/encrypted"); return }
                lock.lock(); if listings.count >= 16 { listings.removeAll() }; listings[key] = members; lock.unlock()
                completion(rows(members, route: value), nil)
            }
        }
    }
}

// MARK: - CDPSession.swift

// ================================================================
//  CDPSession.swift - Chrome DevTools Protocol session
//  Owns: Chromium process, WebSocket requests, transfer link capture
//  Contract: Callbacks complete once; pending handlers are cleaned up
// ================================================================

// Set gofile-play (owner 2026-12-06 00:26: "your gofile change worked in the index layer and listed the link's content, but it
// does not open it. I tried three different items and none of them opened. this player could stream from gofile before").
// Log 00:20: the listing gave each video its store link and the account token; mpv got that token as a bearer header and an
// accountToken cookie with a short fixed user agent, and "Failed to open" all three links with no reason in any log.
// Before a video goes to mpv, one two-byte range request checks the store link with the headers the browser itself sends when
// the site downloads a file (the browser's user agent, its cookie jar for that link, the site as referer), and with the old set
// for comparison; when both are refused, the same link on the file-* host is tried. Every answer is a "[gofile] play" line in
// gor_direct.log with its HTTP status and the start of the server's reply, and mpv gets the first set the server accepts.
enum GofilePlayback {
    struct Headers {
        let url: String
        let token: String
        let cookie: String
        let userAgent: String
        let referer: String
        // The signed form playMedia reads: url|gofile-token=|cookie=|ua=|referer=.
        var signed: String {
            var text: String = "\(url)|gofile-token=\(token)|cookie=\(cookie)"
            if !userAgent.isEmpty { text += "|ua=\(userAgent)" }
            if !referer.isEmpty { text += "|referer=\(referer)" }
            return text
        }
    }
    static let fixedUserAgent: String = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7)"
    static let siteReferer: String = "https://gofile.io/"

    // Claims a one-time start from whichever callback comes first.
    final class Once {
        private let lock = NSLock()
        private var done = false
        func claim() -> Bool {
            lock.lock(); defer { lock.unlock() }
            if done { return false }
            done = true
            return true
        }
    }

    private final class Answers {
        private let lock = NSLock()
        private var values: [String: (Int, String)] = [:]
        func set(_ key: String, _ value: (Int, String)) { lock.lock(); values[key] = value; lock.unlock() }
        func get(_ key: String) -> (Int, String) { lock.lock(); defer { lock.unlock() }; return values[key] ?? (-1, "no answer") }
    }

    // Text that may not travel inside the signed form or an HTTP header line.
    static func safe(_ text: String) -> Bool {
        text.rangeOfCharacter(from: CharacterSet(charactersIn: "|\r\n")) == nil
    }

    static func isSubtitle(_ url: String) -> Bool {
        let path: String = URL(string: url)?.path ?? ""
        let ext: String = (path as NSString).pathExtension.lowercased()
        return ["srt", "ass", "ssa", "vtt"].contains(ext)
    }

    // The same link on the file-* host (the older API route used file-* for store-* links).
    static func fileHost(_ url: String) -> String? {
        guard var parts = URLComponents(string: url), let host = parts.host, host.hasPrefix("store-") else { return nil }
        parts.host = "file-" + String(host.dropFirst("store-".count))
        return parts.string
    }

    private static func accepted(_ status: Int) -> Bool { (200..<300).contains(status) }

    private static func describe(_ answer: (Int, String)) -> String {
        if answer.0 < 0 { return "no answer (\(answer.1.prefix(120)))" }
        if accepted(answer.0) { return "HTTP \(answer.0)" }
        return "HTTP \(answer.0) \"\(answer.1.prefix(120))\""
    }

    static func probe(_ headers: Headers, completion: @escaping ((Int, String)) -> Void) {
        guard let address = URL(string: headers.url) else { completion((-1, "invalid link")); return }
        var request = URLRequest(url: address, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 9)
        request.httpMethod = "GET"
        request.httpShouldHandleCookies = false
        request.setValue("bytes=0-1", forHTTPHeaderField: "Range")
        request.setValue(headers.userAgent.isEmpty ? fixedUserAgent : headers.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("Bearer \(headers.token)", forHTTPHeaderField: "Authorization")
        request.setValue(headers.cookie, forHTTPHeaderField: "Cookie")
        if !headers.referer.isEmpty { request.setValue(headers.referer, forHTTPHeaderField: "Referer") }
        let configuration: URLSessionConfiguration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        let session: URLSession = URLSession(configuration: configuration)
        session.dataTask(with: request) { data, response, error in
            let status: Int = (response as? HTTPURLResponse)?.statusCode ?? -1
            let body: String = String(decoding: (data ?? Data()).prefix(160), as: UTF8.self)
            let reply: String = error.map { $0.localizedDescription } ?? body
            let flat: String = reply.replacingOccurrences(of: "\r", with: " ").replacingOccurrences(of: "\n", with: " ")
            session.finishTasksAndInvalidate()
            completion((status, flat))
        }.resume()
    }

    // Calls back on main with the signed form mpv gets. A subtitle companion is not checked (it follows its video's headers).
    // A video refused with every set still goes to mpv with the browser set, so mpv's own attempt is no worse than before.
    static func choose(url: String, token: String, browserCookie: String, browserUserAgent: String,
                       completion: @escaping (String) -> Void) {
        let browser: Headers = Headers(url: url, token: token, cookie: browserCookie, userAgent: browserUserAgent, referer: siteReferer)
        let old: Headers = Headers(url: url, token: token, cookie: "accountToken=\(token)", userAgent: "", referer: "")
        let name: String = URL(string: url)?.lastPathComponent ?? url
        if isSubtitle(url) {
            DispatchQueue.main.async { completion(browser.signed) }
            return
        }
        let answers: Answers = Answers()
        let group: DispatchGroup = DispatchGroup()
        group.enter()
        probe(browser) { answer in answers.set("browser", answer); group.leave() }
        group.enter()
        probe(old) { answer in answers.set("old", answer); group.leave() }
        group.notify(queue: .main) {
            let browserAnswer: (Int, String) = answers.get("browser")
            let oldAnswer: (Int, String) = answers.get("old")
            print("[gofile] play \(name): browser headers -> \(describe(browserAnswer)); old headers -> \(describe(oldAnswer))")
            if accepted(browserAnswer.0) {
                print("[gofile] play \(name): mpv gets the browser headers")
                completion(browser.signed); return
            }
            if accepted(oldAnswer.0) {
                print("[gofile] play \(name): mpv gets the old headers")
                completion(old.signed); return
            }
            guard let alternate = fileHost(url) else {
                print("[gofile] play \(name): the store server refused every header set; mpv tries the browser headers")
                completion(browser.signed); return
            }
            let moved: Headers = Headers(url: alternate, token: token, cookie: browserCookie,
                                         userAgent: browserUserAgent, referer: siteReferer)
            probe(moved) { answer in
                DispatchQueue.main.async {
                    print("[gofile] play \(name): file-* host -> \(describe(answer))")
                    if accepted(answer.0) {
                        print("[gofile] play \(name): mpv gets the file-* host link with the browser headers")
                        completion(moved.signed)
                    } else {
                        print("[gofile] play \(name): the store server refused every header set; mpv tries the browser headers")
                        completion(browser.signed)
                    }
                }
            }
        }
    }
}

// Gofile folder companion revision: 260930.1
// MARK: - CDPSession

// ================================================================
//  CDPSession - CDPSession
// ================================================================
final class CDPSession {
    // MARK: - Chromium
    private static var gofileCache: [String: (files: [ArchiveFile], timestamp: Date)] = [:]
    private static let gofileCacheTTL: TimeInterval = 300
    private var process: Process?
    private var userDataDir: String = ""
    private var debugPort: Int = 0
    
    // MARK: - WebSocket
    private var wsTask: URLSessionWebSocketTask?
    private var nextId = 1
    private var pending: [Int: ([String: Any]) -> Void] = [:]
    private var eventHandlers: [String: ([String: Any]) -> Void] = [:]
    
    // MARK: - Link Types
    enum LinkType {
        case transferIt
        case transferItFolder(shareURL: String, folderHandle: String)
        case mega(folderId: String, key: String)
        case megaFolder(shareURL: String, folderHandle: String)
        case megaFile(handle: String, key: String)
        case gofile(contentId: String)
        case gofileFolder(contentId: String)
        case gofileDirect(signed: String)
        case googleDriveFile(fileId: String)
        case googleDriveFolder(folderId: String)
        case pixeldrain(fileId: String)
        case archiveOrgProfile(username: String)
        case archiveOrgItem(identifier: String)
    }
    
    /// Parsed admission: provider routes are decided from scheme, host and path, never from
    /// substrings of the whole URL (a query or path containing "transfer.it" is not transfer.it).
    private struct ParsedLink {
        let host: String      // lowercased
        let path: String      // percent-decoded path, starts with "/"
        let query: String
        func host(is name: String) -> Bool { host == name || host.hasSuffix("." + name) }
        func pathAfter(_ prefix: String) -> String? {
            guard path.hasPrefix(prefix) else { return nil }
            return String(path.dropFirst(prefix.count))
        }
        func firstSegment(after prefix: String) -> String? {
            pathAfter(prefix)?.split(separator: "/").first.map(String.init)
        }
    }
    private static func parsedLink(_ url: String) -> ParsedLink? {
        guard let c = URLComponents(string: url), let scheme = c.scheme?.lowercased(),
              scheme == "http" || scheme == "https", let host = c.host?.lowercased(), !host.isEmpty
        else { return nil }
        return ParsedLink(host: host, path: c.path, query: c.query ?? "")
    }

    static func classifyURL(_ url: String) -> LinkType? {
        // Internal pseudo-links are not URLs; keep them first and unchanged.
        if url.hasPrefix("mega-folder::") {
            let parts = url.components(separatedBy: "::")
            let shareURL = parts.count > 1 ? parts[1] : ""
            let handle   = parts.count > 2 ? parts[2] : ""
            return .megaFolder(shareURL: shareURL, folderHandle: handle)
        }
        if url.hasPrefix("transferit-folder::") {
            let parts = url.components(separatedBy: "::")
            let shareURL = parts.count > 1 ? parts[1] : ""
            let handle   = parts.count > 2 ? parts[2] : ""
            return .transferItFolder(shareURL: shareURL, folderHandle: handle)
        }
        if url.hasPrefix("gofile-folder::") {
            let contentId = url.components(separatedBy: "::").count > 1
                ? url.components(separatedBy: "::")[1] : ""
            return .gofileFolder(contentId: contentId)
        }
        if url.hasPrefix("gofile-direct::") {
            return .gofileDirect(signed: url)
        }
        guard let link = parsedLink(url) else { return nil }
        // The mega.nz key lives in the fragment; read it from the original string.
        let fragment = url.firstIndex(of: "#").map { String(url[url.index(after: $0)...]) } ?? ""
        if link.host(is: "mega.nz") {
            if let rest = link.pathAfter("/folder/") {
                return .mega(folderId: rest.split(separator: "/").first.map(String.init) ?? "", key: fragment)
            }
            if let rest = link.pathAfter("/file/") {
                return .megaFile(handle: rest.split(separator: "/").first.map(String.init) ?? "", key: fragment)
            }
        }
        if link.host(is: "transfer.it") { return .transferIt }
        if link.host(is: "gofile.io") {
            if link.path.hasPrefix("/download/") || link.host != "gofile.io" { return .gofile(contentId: "") }
            if let id = link.firstSegment(after: "/d/") { return .gofile(contentId: id) }
        }
        if link.host == "drive.google.com" {
            if let id = link.firstSegment(after: "/file/d/") { return .googleDriveFile(fileId: id) }
            if let id = link.firstSegment(after: "/drive/folders/") { return .googleDriveFolder(folderId: id) }
            if link.path == "/uc", link.query.contains("export=download") { return .googleDriveFile(fileId: "") }
        }
        if link.host == "drive.usercontent.google.com", link.path == "/download" {
            let id = URLComponents(string: url)?.queryItems?.first(where: { $0.name == "id" })?.value ?? ""
            return .googleDriveFile(fileId: id)
        }
        if link.host(is: "pixeldrain.com") {
            if let rest = link.pathAfter("/u/") { return .pixeldrain(fileId: rest.split(separator: "/").first.map(String.init) ?? "") }
            if let rest = link.pathAfter("/api/file/") { return .pixeldrain(fileId: rest.split(separator: "/").first.map(String.init) ?? "") }
        }
        if link.host(is: "archive.org") {
            if let rest = link.pathAfter("/details/@") {
                let username = rest.split(separator: "/").first.map(String.init) ?? ""
                return username.isEmpty ? nil : .archiveOrgProfile(username: username)
            }
            if let rest = link.pathAfter("/download/") {
                let identifier = rest.split(separator: "/").first.map(String.init) ?? ""
                return identifier.isEmpty ? nil : .archiveOrgItem(identifier: identifier)
            }
        }
        return nil
    }

    // MARK: - State
    private enum State {
        case idle
        case navigating
        case fetchingFiles
        case capturingURL
        case done
    }
    private var state: State = .idle
    private let stateLock = NSLock()
    
    private func setState(_ newState: State) {
        stateLock.lock()
        state = newState
        stateLock.unlock()
    }
    
    private func isState(_ checkState: State) -> Bool {
        stateLock.lock()
        defer { stateLock.unlock() }
        return state == checkState
    }
    
    // MARK: - Launch & Connect
    
    func start() throws {
        try launchChromium()
        let wsURL = try resolveWebSocketURL()
        connectWebSocket(wsURL)
        sendCommand("Network.enable")
        sendCommand("Page.enable")
        sendCommand("Runtime.enable")
    }
    
    // Fresh capture contract: launch/endpoint discovery on resolver worker;
    // WebSocket handlers, commands and retirement on main, like dispatch().
    func prepareCaptureTransport() throws -> URL {
        try launchChromium()
        return try resolveWebSocketURL()
    }

    func activateCaptureTransport(_ url: URL) {
        dispatchPrecondition(condition: .onQueue(.main))
        connectWebSocket(url)
        sendCommand("Network.enable")
        sendCommand("Page.enable")
        sendCommand("Runtime.enable")
    }

    func retireCaptureTransport() {
        dispatchPrecondition(condition: .onQueue(.main))
        activeCaptureID = nil
        setState(.done)
        wsTask?.cancel(with: .normalClosure, reason: nil)
        wsTask = nil
        pending.removeAll()
        eventHandlers.removeAll()
        let retiredProcess = process
        let retiredDirectory = userDataDir
        process = nil
        userDataDir = ""
        // Never waitUntilExit on main. Cleanup is bounded even when Chromium
        // does not honor SIGTERM; do not hold URL completion behind teardown.
        DispatchQueue.global(qos: .utility).async {
            if let p = retiredProcess, p.isRunning {
                p.terminate()
                let deadline = Date().addingTimeInterval(1.0)
                while p.isRunning && Date() < deadline { usleep(20_000) }
                if p.isRunning { kill(p.processIdentifier, SIGKILL) }
            }
            if let p = retiredProcess { QuitChildKiller.shared.unregisterIfStopped(p) }
            // The exact child's termination handler alone removes its profile
            // and acknowledges resource exit; SIGKILL submission is not exit.
            _ = retiredDirectory
        }
    }

    private func launchChromium() throws {
        guard let bin = GORResources.vendor()?
            .appendingPathComponent(ArchiveConfig.chromiumPathUnderVendor).path,
            FileManager.default.isExecutableFile(atPath: bin) else {
            throw ArchiveError.chromiumNotFound
        }
        
        AppDelegate.checkChromiumOnUse(binary: bin)

        debugPort = 0
        let playerResources = PlayerSessionContext.shared
        let resourceProducer = try playerResources?.register(kind: "chromium-resource", barriers: ["exit"])
        userDataDir = try PlayerRuntimeResources.path("gor-chrome-\(UUID().uuidString)")
        try FileManager.default.createDirectory(atPath: userDataDir, withIntermediateDirectories: false,
                                                attributes: [.posixPermissions: 0o700])

        let p = Process()
        p.executableURL = URL(fileURLWithPath: bin)
        p.arguments = [
            "--headless=new",
            "--remote-debugging-port=\(debugPort)",
            "--user-data-dir=\(userDataDir)",
            "--no-first-run",
            "--no-default-browser-check",
            "--disable-gpu",
            "--disable-software-rasterizer",
            "--disable-dev-shm-usage",
            "--no-sandbox",
            "--window-size=1920,1080",
            "--disable-blink-features=AutomationControlled",
            "--network-timeout=15000",
            "about:blank",
        ]
        // Crashpad uses the default Chrome data directory even when
        // --user-data-dir is set. Scope its mutable database to this launch.
        // This resource is not a log root and is not deleted on leader exit.
        let crashDirectory = URL(fileURLWithPath: userDataDir, isDirectory: true)
            .appendingPathComponent("Crashpad", isDirectory: true).path
        try FileManager.default.createDirectory(atPath: crashDirectory, withIntermediateDirectories: false,
                                                attributes: [.posixPermissions: 0o700])
        var environment = ProcessInfo.processInfo.environment
        environment["BREAKPAD_DUMP_LOCATION"] = crashDirectory
        p.environment = environment
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        let ownedProfile = userDataDir
        p.terminationHandler = { _ in
            do {
                // Handler belongs to this exact Process and immutable profile.
                // Cleanup failure must not acknowledge a completed resource.
                // Leader exit is not proof that all profile writers exited.
                // Keep this non-log resource out of publisher deletion.
                _ = ownedProfile
                if let context = playerResources, let producer = resourceProducer {
                    try context.observe("exit", producer: producer)
                }
            } catch { NSLog("[GOR] Chromium resource exit evidence pending") }
        }
        do { try p.run() }
        catch {
            // A registered launch failure stays pending, never invents exit.
            throw error
        }
        process = p
        QuitChildKiller.shared.register(p)
        
        let deadline = Date().addingTimeInterval(10)
        while Date() < deadline {
            guard p.isRunning else { throw ArchiveError.chromiumTimeout }
            if let text = try? String(contentsOfFile: userDataDir + "/DevToolsActivePort", encoding: .utf8),
               let first = text.split(separator: "\n").first, let actual = Int(first), (1...65535).contains(actual) {
                debugPort = actual
            }
            if debugPort > 0, let url = URL(string: "http://127.0.0.1:\(debugPort)/json/version"),
               let _ = try? Data(contentsOf: url) {
                return
            }
            usleep(100_000)
        }
        retireCaptureTransport()
        throw ArchiveError.chromiumTimeout
    }
    
    private func resolveWebSocketURL() throws -> URL {
        let endpoints = [
            "http://127.0.0.1:\(debugPort)/json/list",
            "http://127.0.0.1:\(debugPort)/json",
        ]
        
        for ep in endpoints {
            guard let url = URL(string: ep),
                  let data = try? Data(contentsOf: url),
                  let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
                  let ws = arr.first?["webSocketDebuggerUrl"] as? String,
                  let wsURL = URL(string: ws)
            else { continue }
            return wsURL
        }
        throw ArchiveError.cdpNoTarget
    }
    
    // MARK: - WebSocket
    
    private func connectWebSocket(_ url: URL) {
        Diag.log("[TRACE CDPSession] connecting WebSocket to \(url)")
        wsTask = URLSession.shared.webSocketTask(with: url)
        wsTask?.resume()
        receiveLoop()
    }
    
    private func receiveLoop() {
        wsTask?.receive { [weak self] result in
            guard let self, self.isState(.done) == false else { return }
            switch result {
            case .success(.string(let text)):
                DispatchQueue.main.async { [weak self] in self?.dispatch(text) }
            case .success(.data):
                Diag.log("[TRACE CDPSession] receiveLoop got unexpected .data frame, ignoring")
            case .failure(let error):
                Diag.log("[TRACE CDPSession] receiveLoop FAILED: \(error.localizedDescription) — WebSocket is dead, no further CDP responses will arrive")
                return
            @unknown default:
                break
            }
            self.receiveLoop()
        }
    }
    
    private func dispatch(_ text: String) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return }
        
        if let id = json["id"] as? Int {
            if let callback = pending.removeValue(forKey: id) {
                callback(json)
            }
            return
        }
        
        if let method = json["method"] as? String,
           let params = json["params"] as? [String: Any] {
            eventHandlers[method]?(params)
        }
    }
    
    @discardableResult
    private func sendCommand(_ method: String,
                             params: [String: Any] = [:],
                             completion: (([String: Any]) -> Void)? = nil) -> Int {
        let id = nextId
        nextId += 1
        
        var obj: [String: Any] = ["id": id, "method": method]
        if !params.isEmpty {
            obj["params"] = params
        }
        
        if let cb = completion {
            pending[id] = cb
        }
        
        guard let data = try? JSONSerialization.data(withJSONObject: obj),
              let str = String(data: data, encoding: .utf8)
        else {
            Diag.log("[TRACE CDPSession] sendCommand(\(method)) failed to serialize params, not sent")
            return id
        }
        
        if wsTask == nil {
            Diag.log("[TRACE CDPSession] sendCommand(\(method)) called but wsTask is nil — nothing will be sent")
        }
        
        wsTask?.send(.string(str)) { error in
            if let error {
                Diag.log("[TRACE CDPSession] sendCommand(\(method)) send FAILED: \(error.localizedDescription)")
            }
        }
        return id
    }
    
    // MARK: - Public API
    
    func fetchFileList(transferURL url: String, completion: @escaping ([ArchiveFile]) -> Void) {
        setState(.fetchingFiles)
        
        guard let linkType = CDPSession.classifyURL(url) else {
            completion([])
            return
        }
        
        switch linkType {
        case .gofileDirect:
            setState(.idle)
            completion([])
            return
            
        case .gofile(let contentId):
            resolveGofileFilesCDP(contentId:contentId, transferURL:url) { files, _ in completion(files) }
            return

        case .gofileFolder(let contentId):
            resolveGofileFilesCDP(contentId: contentId, transferURL: url) { files, _ in
                completion(files)
            }
            return
            
        case .googleDriveFolder(let folderId):
            resolveDriveFolder(folderId: folderId) { [weak self] driveFiles in
                let files = driveFiles.map { dict in
                    let isFolder = dict["folder"] == "true"
                    let url = isFolder ? "https://drive.google.com/drive/folders/\(dict["id"] ?? "")" : "\(ArchiveConfig.driveDownloadTemplate)\(dict["id"] ?? "")"
                    return ArchiveFile(
                        name: dict["name"] ?? "Unknown",
                        size: isFolder ? "📁" : "",
                        elementId: dict["id"] ?? "",
                        transferURL: url,
                        isFolder: isFolder
                    )
                }
                self?.setState(.idle)
                completion(files)
            }
            return
            
        case .googleDriveFile(let fileId):
            let file = ArchiveFile(
                name: "Drive File",
                size: "",
                elementId: fileId,
                transferURL: "\(ArchiveConfig.driveDownloadTemplate)\(fileId)", isFolder: false
                )
            setState(.idle)
            completion([file])
            return
            
        case .transferItFolder(let shareURL, let folderHandle):
            fetchTransferItNodes(shareURL: shareURL, parentHandle: folderHandle, completion: completion)
            return

        case .transferIt:
            fetchTransferItNodes(shareURL: url, parentHandle: nil, completion: completion)

            /* DispatchQueue.main.asyncAfter(deadline: .now() + ArchiveConfig.fileListTimeout) { [weak self] in
                guard let self, self.isState(.fetchingFiles) else { return }
                self.setState(.idle)
                completion([])
            } */

        case .megaFolder(let shareURL, let folderHandle):
            fetchMegaNodes(shareURL: shareURL, parentHandle: folderHandle, completion: completion)
            return

        case .mega:
            fetchMegaNodes(shareURL: url, parentHandle: nil, completion: completion)

        case .megaFile:
            // Single-file links never reach CDP - TransferResolver.fetchFiles
            // answers them directly; defensive only.
            setState(.idle)
            completion([])
            return
            
        case .pixeldrain:
            setState(.idle)
            completion([])
            return

        case .archiveOrgProfile, .archiveOrgItem:
            setState(.idle)
            completion([])
            return
        }
    }
    
    private func fetchTransferItNodes(shareURL: String, parentHandle: String?, completion: @escaping ([ArchiveFile]) -> Void) {
        let parentHandleJS = parentHandle ?? ""

        func readFromMd() {
            let js = """
            (function() {
                if (typeof M === 'undefined' || !M.d) return JSON.stringify({error: 'M_not_ready'});
                var videoExts = ['mkv','mp4','avi','webm','mov','ts','m2ts','mpg','mpeg','wmv','flv','ogv','divx','vob'];
                function isVideo(name) {
                    var ext = (name || '').split('.').pop().toLowerCase();
                    return videoExts.indexOf(ext) !== -1;
                }
                var parentId = '\(parentHandleJS)' || M.RootID;
                var nodes = Object.values(M.d).filter(function(n) { return n.p === parentId; });
                var result = nodes.map(function(n) {
                    var isFolder = n.t === 1;
                    var sizeStr = '';
                    if (!isFolder && n.s) {
                        var mb = n.s / 1048576;
                        sizeStr = mb >= 1024 ? (mb/1024).toFixed(2) + ' GB' : mb.toFixed(0) + ' MB';
                    }
                    return { h: n.h, name: n.name, isFolder: isFolder, size: sizeStr, isVideo: !isFolder && isVideo(n.name) };
                }).filter(function(n) { return n.isFolder || n.isVideo; });
                return JSON.stringify({parentId: parentId, nodes: result});
            })()
            """

            func tryRead(attemptsLeft: Int) {
                sendCommand("Runtime.evaluate", params: ["expression": js, "returnByValue": true]) { [weak self] response in
                    guard let self, self.isState(.fetchingFiles) else { return }

                    guard let result  = response["result"] as? [String: Any],
                          let value   = result["result"] as? [String: Any],
                          let jsonStr = value["value"] as? String,
                          let data    = jsonStr.data(using: .utf8),
                          let dict    = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
                    else {
                        Diag.log("🔄 Transfer.it parse error, attemptsLeft=\(attemptsLeft)")
                        guard attemptsLeft > 0 else {
                            print("⚠️ Transfer.it nodes unreadable, giving up")
                            self.setState(.idle)
                            completion([])
                            return
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { tryRead(attemptsLeft: attemptsLeft - 1) }
                        return
                    }

                    if dict["error"] != nil {
                        // One shared budget for every failure mode - the old
                        // reset-to-8 made an unreadable share retry forever.
                        guard attemptsLeft > 0 else {
                            print("⚠️ Transfer.it M.d never became ready, giving up")
                            self.setState(.idle)
                            completion([])
                            return
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { tryRead(attemptsLeft: attemptsLeft - 1) }
                        return
                    }

                    guard let nodes = dict["nodes"] as? [[String: Any]] else {
                        Diag.log("🔄 Transfer.it nodes parse error, attemptsLeft=\(attemptsLeft)")
                        guard attemptsLeft > 0 else {
                            print("⚠️ Transfer.it nodes unreadable, giving up")
                            self.setState(.idle)
                            completion([])
                            return
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { tryRead(attemptsLeft: attemptsLeft - 1) }
                        return
                    }

                    let files: [ArchiveFile] = nodes.compactMap { node in
                        guard let h    = node["h"]    as? String, !h.isEmpty,
                              let name = node["name"] as? String, !name.isEmpty else { return nil }
                        let isFolder = node["isFolder"] as? Bool ?? false
                        let isRoot = (parentHandle == nil)
                        let cleanShare = shareURL.components(separatedBy: "::").last ?? shareURL
                        let effectiveURL = (isRoot && !isFolder) ? cleanShare : "transferit-folder::\(cleanShare)::\(h)"
                        return ArchiveFile(name: name,
                                           size: node["size"] as? String ?? "",
                                           elementId: h,
                                           transferURL: effectiveURL,
                                           isFolder: isFolder)
                    }.sorted {
                        if $0.isFolder != $1.isFolder { return $0.isFolder }
                        return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
                    }
                    print("Transfer.it M.d: \(files.count) items")
                    self.setState(.idle)
                    completion(files)
                }
            }
            tryRead(attemptsLeft: 8)
        }

        if parentHandle != nil {
            readFromMd()
        } else {
            sendCommand("Page.navigate", params: ["url": shareURL])
            DispatchQueue.main.asyncAfter(deadline: .now() + ArchiveConfig.pageSettleDelay) { [weak self] in
                guard let self, self.isState(.fetchingFiles) else { return }
                self.sendCommand("Runtime.evaluate", params: [
                    "expression": "document.querySelector('.js-view-content')?.click()"
                ])
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                    readFromMd()
                }
            }
        }
    }
    
    // MARK: - Mega.nz (independent of transfer.it — different domain, own case,
    private static func megaNodeKeyString(handle: String, rawK: Any?) -> String? {
        guard let words = rawK as? [Any], !words.isEmpty else { return nil }
        var bytes = [UInt8]()
        bytes.reserveCapacity(words.count * 4)
        for word in words {
            let signed: Int32
            if let n = word as? NSNumber {
                signed = n.int32Value
            } else if let s = word as? String, let parsed = Int32(s) {
                signed = parsed
            } else {
                Diag.log("[TRACE fetchMegaNodes] megaNodeKeyString: unexpected k element shape \(word), aborting for handle=\(handle)")
                return nil
            }
            let unsigned = UInt32(bitPattern: signed)
            bytes.append(UInt8((unsigned >> 24) & 0xff))
            bytes.append(UInt8((unsigned >> 16) & 0xff))
            bytes.append(UInt8((unsigned >> 8) & 0xff))
            bytes.append(UInt8(unsigned & 0xff))
        }
        let base64url = Data(bytes)
            .base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        return "\(handle):\(base64url)"
    }

    private func fetchMegaNodes(shareURL: String, parentHandle: String?, completion: @escaping ([ArchiveFile]) -> Void) {
        let parentHandleJS = parentHandle ?? ""

        func readFromMd() {
            let js = """
            (function() {
                if (typeof M === 'undefined' || !M.d) return JSON.stringify({error: 'M_not_ready'});
                var videoExts = ['mkv','mp4','avi','webm','mov','ts','m2ts','mpg','mpeg','wmv','flv','ogv','divx','vob'];
                function isVideo(name) {
                    var ext = (name || '').split('.').pop().toLowerCase();
                    return videoExts.indexOf(ext) !== -1;
                }
                var parentId = '\(parentHandleJS)' || M.RootID;
                var nodes = Object.values(M.d).filter(function(n) { return n.p === parentId; });
                var result = nodes.map(function(n) {
                    var isFolder = n.t === 1;
                    var sizeStr = '';
                    if (!isFolder && n.s) {
                        var mb = n.s / 1048576;
                        sizeStr = mb >= 1024 ? (mb/1024).toFixed(2) + ' GB' : mb.toFixed(0) + ' MB';
                    }
                    return { h: n.h, name: n.name, isFolder: isFolder, size: sizeStr, isVideo: !isFolder && isVideo(n.name), k: n.k };
                }).filter(function(n) { return n.isFolder || n.isVideo; });
                return JSON.stringify({parentId: parentId, nodes: result});
            })()
            """

            func tryRead(attemptsLeft: Int) {
                sendCommand("Runtime.evaluate", params: ["expression": js, "returnByValue": true]) { [weak self] response in
                    guard let self, self.isState(.fetchingFiles) else {
                        Diag.log("[TRACE fetchMegaNodes] Runtime.evaluate callback fired but state is not fetchingFiles — dropping")
                        return
                    }

                    guard let result  = response["result"] as? [String: Any],
                          let value   = result["result"] as? [String: Any],
                          let jsonStr = value["value"] as? String,
                          let data    = jsonStr.data(using: .utf8),
                          let dict    = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
                    else {
                        Diag.log("[TRACE fetchMegaNodes] parse error on Runtime.evaluate response, attemptsLeft=\(attemptsLeft), raw response=\(response)")
                        guard attemptsLeft > 0 else {
                            print("⚠️ Mega nodes unreadable, giving up")
                            self.setState(.idle)
                            completion([])
                            return
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { tryRead(attemptsLeft: attemptsLeft - 1) }
                        return
                    }

                    if dict["error"] != nil {
                        Diag.log("[TRACE fetchMegaNodes] M_not_ready, attemptsLeft=\(attemptsLeft)")
                        // One shared budget for every failure mode - the old
                        // reset-to-8 made an unreadable share retry forever.
                        guard attemptsLeft > 0 else {
                            print("⚠️ Mega M.d never became ready, giving up")
                            self.setState(.idle)
                            completion([])
                            return
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { tryRead(attemptsLeft: attemptsLeft - 1) }
                        return
                    }

                    guard let nodes = dict["nodes"] as? [[String: Any]] else {
                        Diag.log("[TRACE fetchMegaNodes] nodes field missing/wrong type, dict=\(dict)")
                        guard attemptsLeft > 0 else {
                            print("⚠️ Mega nodes unreadable, giving up")
                            self.setState(.idle)
                            completion([])
                            return
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { tryRead(attemptsLeft: attemptsLeft - 1) }
                        return
                    }

                    let files: [ArchiveFile] = nodes.compactMap { node in
                        guard let h    = node["h"]    as? String, !h.isEmpty,
                              let name = node["name"] as? String, !name.isEmpty else { return nil }
                        let isFolder = node["isFolder"] as? Bool ?? false
                        let isRoot = (parentHandle == nil)
                        let cleanShare = shareURL.components(separatedBy: "::").last ?? shareURL
                        let effectiveURL = (isRoot && !isFolder) ? cleanShare : "mega-folder::\(cleanShare)::\(h)"
                        let nodeKey = Self.megaNodeKeyString(handle: h, rawK: node["k"])
                        return ArchiveFile(name: name,
                                           size: node["size"] as? String ?? "",
                                           elementId: h,
                                           transferURL: effectiveURL,
                                           isFolder: isFolder,
                                           nodeKey: nodeKey)
                    }.sorted {
                        if $0.isFolder != $1.isFolder { return $0.isFolder }
                        return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
                    }
                    Diag.log("[DEBUG fetchMegaNodes] \(files.count) items found (parentHandle=\(parentHandle ?? "root"))")
                    self.setState(.idle)
                    completion(files)
                }
            }
            tryRead(attemptsLeft: 8)
        }

        if parentHandle != nil {
            Diag.log("[TRACE fetchMegaNodes] subfolder request, handle=\(parentHandle ?? ""), reading from in-memory M.d")
            readFromMd()
        } else {
            Diag.log("[TRACE fetchMegaNodes] root request, navigating to \(shareURL)")
            sendCommand("Page.navigate", params: ["url": shareURL])
            DispatchQueue.main.asyncAfter(deadline: .now() + ArchiveConfig.pageSettleDelay) { [weak self] in
                guard let self, self.isState(.fetchingFiles) else {
                    Diag.log("[TRACE fetchMegaNodes] page-settle callback fired but state is not fetchingFiles — dropping")
                    return
                }
                Diag.log("[TRACE fetchMegaNodes] page settled, attempting to click view-content equivalent")
                self.sendCommand("Runtime.evaluate", params: [
                    "expression": "document.querySelector('.js-view-content')?.click()"
                ])
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                    readFromMd()
                }
            }
        }
    }
    
    // MARK: - Gofile HTTP API
    
    func resolveGofileFilesAPI(contentId: String, transferURL: String, completion: @escaping ([ArchiveFile]) -> Void) {
        print("🔍 Gofile API: contentId=\(contentId)")
        
        guard let accountURL = URL(string: "\(ArchiveConfig.gofileAPIBase)/accounts") else {
            completion([]); return
        }
        var req = URLRequest(url: accountURL)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        URLSession.shared.dataTask(with: req) { [weak self] data, _, _ in
            guard let self, let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let tokenData = json["data"] as? [String: Any],
                  let token = tokenData["token"] as? String else {
                DispatchQueue.main.async { completion([]) }; return
            }
            let ts = Int64(Date().timeIntervalSince1970 / 14400)
            let raw = "\(ArchiveConfig.gofileUserAgent)::en-US::\(token)::\(ts)::\(ArchiveConfig.gofileWT)"
            let hash = self.sha256(raw)
            self.fetchGofileContent(contentId: contentId, token: token, hash: hash, transferURL: transferURL, completion: completion)
        }.resume()
    }
    
    private func fetchGofileContent(contentId: String, token: String, hash: String, transferURL: String, completion: @escaping ([ArchiveFile]) -> Void) {
        guard let url = URL(string: "\(ArchiveConfig.gofileAPIBase)/contents/\(contentId)") else {
            completion([]); return
        }
        var req = URLRequest(url: url)
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue(hash, forHTTPHeaderField: "X-Website-Token")
        req.setValue("en-US", forHTTPHeaderField: "X-BL")
        req.setValue(ArchiveConfig.gofileUserAgent, forHTTPHeaderField: "User-Agent")
        
        URLSession.shared.dataTask(with: req) { data, resp, _ in
            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let status = json["status"] as? String, status == "ok",
                  let dataDict = json["data"] as? [String: Any],
                  let children = dataDict["children"] as? [String: Any] ?? dataDict["childs"] as? [String: Any]
            else {
                DispatchQueue.main.async { completion([]) }; return
            }
            
            var files: [ArchiveFile] = []
            for (_, child) in children {
                guard let childDict = child as? [String: Any],
                      let name = childDict["name"] as? String,
                      let id = childDict["id"] as? String ?? childDict["code"] as? String
                else { continue }
                let lower = name.lowercased()
                let isVideo = ArchiveConfig.videoExtensions.contains(where: { lower.hasSuffix(".\($0)") })
                if isVideo || ["srt", "ass", "ssa", "vtt"].contains((name as NSString).pathExtension.lowercased()) {
                    let link = childDict["link"] as? String ?? ""
                    let cdnURL = link.isEmpty ? "" : link.replacingOccurrences(of: "store-", with: "file-")
                    let fileTransferURL = cdnURL.isEmpty ? transferURL : "gofile-direct::\(token)::\(cdnURL)"
                    files.append(ArchiveFile(name: name, size: childDict["size"] as? String ?? "", elementId: id, transferURL: fileTransferURL, isFolder: false, gofileFolderID: contentId))
                    continue
                }
                if (childDict["type"] as? String) == "folder" {
                    files.append(ArchiveFile(name: name, size: "📁", elementId: id,
                                              transferURL: "https://gofile.io/d/\(id)", isFolder: true))
                } else {
                    files.append(ArchiveFile(name: "⚠️ \(name)", size: "desteklenmiyor", elementId: id,
                                              transferURL: "gofile-unresolved::\(id)", isFolder: false))
                }
            }
            print("📂 Gofile API: \(files.count) items")
            DispatchQueue.main.async { completion(files) }
        }.resume()
    }
    
    private func sha256(_ str: String) -> String {
        let data = Data(str.utf8)
        var digest = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        data.withUnsafeBytes { _ = CC_SHA256($0.baseAddress, CC_LONG(data.count), &digest) }
        return digest.map { String(format: "%02hhx", $0) }.joined()
    }
        
    // Read the page's own contents response only after its body has finished.
    // Keep the DOM route as a bounded fallback, not an empty-success shortcut.
    func resolveGofileFilesCDP(contentId: String, transferURL: String,
                               completion: @escaping ([ArchiveFile], String?) -> Void) {
        if !Thread.isMainThread {
            DispatchQueue.main.async { [weak self] in
                self?.resolveGofileFilesCDP(contentId:contentId, transferURL:transferURL, completion:completion)
            }
            return
        }
        guard contentId.range(of: #"^[A-Za-z0-9_-]{4,80}$"#, options: .regularExpression) != nil else {
            completion([], "Invalid Gofile folder code"); return
        }
        setState(.fetchingFiles)
        var accountToken = ""
        var primaryDone = false
        var delivered = false
        var requests = Set<String>()
        var responseIds = Set<String>()
        var completedIds = Set<String>()
        var extraHeaders: [String: [String: Any]] = [:]
        // Set gofile-pages (owner 2026-12-06 00:03, https://gofile.io/d/US36lK: "Gofile folder has more than one page: listing all
        // pages is not implemented"). The site lists a folder page by page; its first /contents response carries one page of
        // children and the folder's childrenCount. The page's own request (address and the headers the site's script set) is
        // kept and replayed inside the page for every page; while those requests run, the network handlers ignore them.
        var contentsRequestURL: String = ""
        var contentsHeaders: [String: String] = [:]
        var paging: Bool = false
        var siteAnswers: Int = 0   // set gofile-trace: api.gofile.io answers seen while the folder opens
        var siteRequests: [String: String] = [:]   // set gofile-warp: api.gofile.io requests by id (method and path)
        let handlerNames = ["Network.requestWillBeSent", "Network.requestWillBeSentExtraInfo",
                            "Network.responseReceived", "Network.loadingFinished", "Network.loadingFailed"]
        func deliver(_ files: [ArchiveFile], _ error: String?) {
            guard !delivered else { return }
            delivered = true
            self.setState(.idle)
            completion(files, error)
        }
        func finish(_ files: [ArchiveFile], _ error: String?) {
            guard !primaryDone, self.isState(.fetchingFiles) else { return }
            primaryDone = true
            for name in handlerNames { self.eventHandlers.removeValue(forKey:name) }
            if let error {
                // Set gofile-pages: in gor_direct.log (Diag.log does not reach the logs the owner sends).
                print("[gofile] folder \(contentId): API-backed route failed: \(error); trying the page's DOM")
                self.resolveGofileFilesDOMLegacy(contentId:contentId, transferURL:transferURL, primaryError:error, completion:deliver)
            } else { deliver(files, nil) }
        }
        func readToken(_ headers: [String: Any]) {
            for (key, value) in headers {
                let name: String = key.lowercased()
                if ["authorization", "x-website-token", "x-bl"].contains(name), let text = value as? String { contentsHeaders[name] = text }
            }
            for (key, value) in headers where key.lowercased() == "authorization" {
                if let auth = value as? String, auth.hasPrefix("Bearer ") {
                    let token = String(auth.dropFirst(7))
                    if token.range(of: #"^[A-Za-z0-9_-]{8,512}$"#, options:.regularExpression) != nil { accountToken = token }
                }
            }
        }
        func list(_ children: [String: Any]) {
            var files: [ArchiveFile] = []
            for child in children.values {
                guard let item = child as? [String: Any], let id = item["id"] as? String, !id.isEmpty,
                      let name = item["name"] as? String, !name.isEmpty, let type = item["type"] as? String else {
                    finish([], "Incomplete Gofile child entry"); return
                }
                if type == "folder" {
                    let code = item["code"] as? String ?? id
                    guard code.range(of: #"^[A-Za-z0-9_-]{4,80}$"#, options:.regularExpression) != nil else {
                        finish([], "Invalid Gofile child folder code"); return
                    }
                    files.append(ArchiveFile(name:name, size:"", elementId:id,
                                             transferURL:"gofile-folder::\(code)", isFolder:true))
                } else if type == "file" {
                    let ext = (name as NSString).pathExtension.lowercased()
                    guard ArchiveConfig.videoExtensions.contains(ext) || ["srt", "ass", "ssa", "vtt"].contains(ext) else { continue }
                    guard let link = item["link"] as? String, let url = URL(string:link), url.scheme == "https",
                          let host = url.host?.lowercased(), host.hasSuffix(".gofile.io"),
                          url.user == nil, url.password == nil, url.path.hasPrefix("/download/"), !accountToken.isEmpty else {
                        finish([], "Gofile media link or account token missing"); return
                    }
                    let bytes = (item["size"] as? NSNumber)?.int64Value ?? 0
                    files.append(ArchiveFile(name:name,
                        size:bytes > 0 ? ByteCountFormatter.string(fromByteCount:bytes, countStyle:.file) : "",
                        elementId:id, transferURL:"gofile-direct::\(accountToken)::\(link)", isFolder:false, gofileFolderID: contentId))
                } else { finish([], "Unknown Gofile child type"); return }
            }
            files.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            print("[gofile-subtitles 260930.1] folder listing: \(files.filter { !$0.isFolder && !$0.isGofileSubtitle }.count) videos, \(files.filter { $0.isGofileSubtitle }.count) subtitles")
            finish(files, nil)
        }
        // Set gofile-pages: every page is read inside the gofile page itself (same origin, same network route as the site,
        // same account token and website token), page 1, 2, ... until the folder's declared count is reached or a page
        // brings nothing new. The page size is the site's own (the replayed address keeps its query).
        func readAllPages(declared: Int) {
            guard let base = URLComponents(string: contentsRequestURL), base.host == "api.gofile.io",
                  let addressData = try? JSONSerialization.data(withJSONObject: [contentsRequestURL], options: []),
                  let headerData = try? JSONSerialization.data(withJSONObject: contentsHeaders, options: []),
                  let addressList = String(data: addressData, encoding: .utf8),
                  let headerText = String(data: headerData, encoding: .utf8) else {
                finish([], "Gofile folder has more than one page and its request was not seen"); return
            }
            paging = true
            let js: String = """
            (async function() {
                var address = \(addressList)[0];
                var headers = \(headerText);
                var declared = \(declared);
                var children = {};
                var count = 0;
                var pages = 0;
                for (var page = 1; page <= 500 && count < declared; page++) {
                    var url = new URL(address);
                    url.searchParams.set('page', String(page));
                    var response = await fetch(url.toString(), {headers: headers});
                    if (!response.ok) return JSON.stringify({error: 'HTTP ' + response.status + ' on page ' + page, count: count});
                    var body = await response.json();
                    if (body.status !== 'ok' || !body.data || !body.data.children)
                        return JSON.stringify({error: 'status ' + body.status + ' on page ' + page, count: count});
                    pages = page;
                    var added = 0;
                    for (var key in body.data.children) {
                        if (!(key in children)) { children[key] = body.data.children[key]; added++; count++; }
                    }
                    if (added === 0) break;
                }
                return JSON.stringify({children: children, count: count, pages: pages});
            })()
            """
            sendCommand("Runtime.evaluate", params: ["expression": js, "awaitPromise": true, "returnByValue": true]) { response in
                paging = false
                let value: [String: Any]? = (response["result"] as? [String: Any])?["result"] as? [String: Any]
                guard let text = value?["value"] as? String, let data = text.data(using: .utf8),
                      let result = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                    finish([], "Gofile pages could not be read"); return
                }
                if let error = result["error"] as? String {
                    print("[gofile] folder \(contentId): page read stopped: \(error)")
                    finish([], "Gofile pages: \(error)"); return
                }
                guard let children = result["children"] as? [String: Any] else {
                    finish([], "Gofile pages returned no entries"); return
                }
                let pages: Int = (result["pages"] as? NSNumber)?.intValue ?? 0
                print("[gofile] folder \(contentId): \(children.count) of \(declared) entries in \(pages) page(s)")
                guard children.count >= declared else {
                    finish([], "Gofile listed \(children.count) of \(declared) entries"); return
                }
                list(children)
            }
        }
        func parseResponse(_ response: [String: Any]) {
            guard !primaryDone, !paging, self.isState(.fetchingFiles), response["result"] != nil else { return }  // failed body read (preflight) is not a verdict
            guard let result = response["result"] as? [String: Any], let body = result["body"] as? String,
                  let data = (result["base64Encoded"] as? Bool == true ? Data(base64Encoded:body) : body.data(using:.utf8)),
                  data.count <= 2_000_000,
                  let envelope = try? JSONSerialization.jsonObject(with:data) as? [String: Any],
                  envelope["status"] as? String == "ok",
                  let folder = envelope["data"] as? [String: Any], folder["type"] as? String == "folder",
                  let children = folder["children"] as? [String: Any] else {
                finish([], "Unreadable or inaccessible Gofile folder response"); return
            }
            let declared: Int = (folder["childrenCount"] as? NSNumber)?.intValue ?? children.count
            if declared > children.count {
                // Set gofile-pages: one page of a longer folder; every page is read (the 100-entry cap is gone).
                print("[gofile] folder \(contentId): first page has \(children.count) of \(declared) entries; reading every page")
                readAllPages(declared: declared)
                return
            }
            guard declared == children.count else {
                finish([], "Gofile listing has \(children.count) entries but declares \(declared)"); return
            }
            list(children)
        }
        func readBody(_ requestId: String) {
            guard !primaryDone, responseIds.contains(requestId), completedIds.contains(requestId) else { return }
            responseIds.remove(requestId)
            self.sendCommand("Network.getResponseBody", params:["requestId":requestId], completion:parseResponse)
        }
        func contentsURL(_ value: Any?) -> Bool {
            guard let value = value as? String, let url = URL(string:value) else { return false }
            return url.scheme == "https" && url.host == "api.gofile.io" && url.path == "/contents/\(contentId)"
        }
        eventHandlers["Network.requestWillBeSentExtraInfo"] = { params in
            guard let id = params["requestId"] as? String, let headers = params["headers"] as? [String: Any] else { return }
            if requests.contains(id) { readToken(headers) }
            else if extraHeaders.count < 256 { extraHeaders[id] = headers }
        }
        eventHandlers["Network.requestWillBeSent"] = { params in
            // Set gofile-warp: every api.gofile.io request the site's script sends, so a failure can name it.
            if !paging, let sent = params["request"] as? [String: Any], let address = sent["url"] as? String,
               let sentURL = URL(string: address), sentURL.host == "api.gofile.io",
               let sentId = params["requestId"] as? String, siteRequests.count < 64 {
                siteRequests[sentId] = "\((sent["method"] as? String) ?? "GET") \(sentURL.path)"
            }
            guard let request = params["request"] as? [String: Any], contentsURL(request["url"]), params["type"] as? String != "Preflight",
                  ((request["method"] as? String) ?? "GET").uppercased() == "GET", let id = params["requestId"] as? String else { return }
            guard !paging else { return }   // set gofile-pages: the replayed page requests are not the page's own
            requests.insert(id)
            if let address = request["url"] as? String { contentsRequestURL = address }
            readToken(request["headers"] as? [String: Any] ?? [:])
            if let headers = extraHeaders.removeValue(forKey:id) { readToken(headers) }
        }
        eventHandlers["Network.responseReceived"] = { params in
            // Set gofile-trace (owner 2026-12-06 00:48: "this time it did not even load the list. it stayed at opening..."):
            // every answer the site's own script gets from api.gofile.io while the folder opens, with its HTTP status.
            if !paging, let seen = params["response"] as? [String: Any], let address = seen["url"] as? String,
               let seenURL = URL(string: address), seenURL.host == "api.gofile.io" {
                let status: Int = (seen["status"] as? NSNumber)?.intValue ?? -1
                siteAnswers += 1
                print("[gofile] folder \(contentId): site request \(seenURL.path) -> HTTP \(status)")
            }
            guard let response = params["response"] as? [String: Any], contentsURL(response["url"]),
                  let id = params["requestId"] as? String, requests.contains(id) else { return }
            responseIds.insert(id); readBody(id)
        }
        eventHandlers["Network.loadingFinished"] = { params in
            guard let id = params["requestId"] as? String, requests.contains(id) || responseIds.contains(id) else { return }
            completedIds.insert(id); readBody(id)
        }
        eventHandlers["Network.loadingFailed"] = { params in
            if let failedId = params["requestId"] as? String, let what = siteRequests[failedId] {
                print("[gofile] folder \(contentId): site request \(what) failed: \((params["errorText"] as? String) ?? "no reason given")")
            }
            guard let id = params["requestId"] as? String, requests.contains(id) else { return }
            print("[gofile] folder \(contentId): contents request failed: \((params["errorText"] as? String) ?? "no reason given")")
            finish([], "Gofile contents request failed")
        }
        // Set gofile-trace: the page load itself, with the browser's answer.
        print("[gofile] folder \(contentId): opening the site page")
        sendCommand("Page.navigate", params:["url":"https://gofile.io/d/\(contentId)"]) { response in
            let result: [String: Any] = response["result"] as? [String: Any] ?? [:]
            let failure: String = (result["errorText"] as? String) ?? ((response["error"] as? [String: Any])?["message"] as? String ?? "")
            print("[gofile] folder \(contentId): site page load \(failure.isEmpty ? "started" : "failed: \(failure)")")
        }
        // Set gofile-warp: a page whose script got no api.gofile.io answer in 15 s is loaded once more.
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self] in
            guard let self, !primaryDone, !paging, siteAnswers == 0, contentsRequestURL.isEmpty else { return }
            print("[gofile] folder \(contentId): no api.gofile.io answer in 15 s (\(siteRequests.count) request(s) sent); loading the page once more")
            // Set gofile-direct: the folder address is opened again (a reload of a page that never loaded reloaded about:blank).
            self.sendCommand("Page.navigate", params: ["url": "https://gofile.io/d/\(contentId)"])
        }
        func armTimeout(_ seconds: Double, extended: Bool) {
            DispatchQueue.main.asyncAfter(deadline:.now()+seconds) { [weak self] in
                guard self != nil else { return }
                // Set gofile-pages: reading the pages after the first gets one window of its own.
                if paging && !extended { armTimeout(60, extended: true); return }
                if paging { finish([], "Gofile pages did not arrive within 60 seconds"); return }
                // Set gofile-trace: what the page shows when the folder never answered (address, title, start of its text).
                let snapshot: String = "JSON.stringify({url: location.href, title: document.title, text: (document.body ? document.body.innerText : '').replace(/\\s+/g, ' ').slice(0, 240)})"
                let answers: Int = siteAnswers
                let request: String = contentsRequestURL.isEmpty ? "the folder request was never sent" : "the folder request was sent"
                DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                    finish([], "Gofile folder did not respond within 35 seconds")
                }
                self?.sendCommand("Runtime.evaluate", params: ["expression": snapshot, "returnByValue": true]) { response in
                    let value: [String: Any] = (response["result"] as? [String: Any])?["result"] as? [String: Any] ?? [:]
                    let page: String = value["value"] as? String ?? "no page answer"
                    print("[gofile] folder \(contentId): no folder answer in 35 s; \(request); \(answers) site answer(s); page \(page)")
                    finish([], "Gofile folder did not respond within 35 seconds")
                }
            }
        }
        armTimeout(35, extended: false)
    }

    // Kept as a maintained fallback if the site's API-backed route changes.
    private func resolveGofileFilesDOMLegacy(contentId: String, transferURL: String, primaryError: String? = nil,
                                             completion: @escaping ([ArchiveFile], String?) -> Void) {
        setState(.fetchingFiles)
        var finished = false
        func finishLegacy(_ files: [ArchiveFile], _ error: String?) {
            guard !finished else { return }
            finished = true
            // Set gofile-trace: the DOM route's result reaches gor_direct.log (its attempts go to Diag.log only).
            print("[gofile] folder \(contentId): page DOM route: \(files.count) entries\(error.map { "; \($0)" } ?? "")")
            self.setState(.idle)
            completion(files, error)
        }
        
        if let cached = CDPSession.gofileCache[contentId],
           Date().timeIntervalSince(cached.timestamp) < CDPSession.gofileCacheTTL {
            print("Gofile cached: \(cached.files.count) videos")
            setState(.idle)
            finishLegacy(cached.files, nil)
            return
        }
        
        let url = "https://gofile.io/d/\(contentId)"
        
        Diag.log("[TRACE resolveGofileFilesCDP] sending Page.navigate to \(url)")
        sendCommand("Page.navigate", params: ["url": url])
        
        var attempts = 0
        let maxAttempts = 16 // guest account boot + SPA listing can exceed ten seconds
        func tryJS() {
            guard !finished else { return }
            attempts += 1
            Diag.log("[TRACE resolveGofileFilesCDP] tryJS() start, attempt=\(attempts), state=\(self.isState(.fetchingFiles) ? "fetchingFiles" : "OTHER")")
            let js = """
            (function() {
                // The current SPA renders API-backed rows; the legacy #filemanager_itemslist is gone.
                var rows = document.querySelectorAll('#fm-list .fm-row[data-id][data-type]');
                var bodyText = (document.body.innerText || '').toLowerCase();
                if (!rows.length) {
                    if (bodyText.indexOf('currently unavailable') !== -1 ||
                        bodyText.indexOf('cannot be used right now') !== -1) return 'api_unavailable';
                    if (bodyText.indexOf('password') !== -1 && document.querySelector('input[type=password]')) return 'access_denied';
                    if (bodyText.indexOf('no items to display') !== -1) return '[]';
                    if (bodyText.indexOf('this file does not exist') !== -1 ||
                        bodyText.indexOf('could not be found') !== -1) return 'not_found';
                    return 'wait';
                }
                var result = [];
                rows.forEach(function(el) {
                    var isFolder = el.getAttribute('data-type') === 'folder';
                    var isVideo = /\\.(mkv|mp4|mov|m4v|avi|webm|wmv|flv|ts|m2ts|mpg|mpeg)$/i.test(
                                      el.querySelector('[data-action="open-file"] p')?.textContent || '');
                    var isSubtitle = /\\.(srt|ass|ssa|vtt)$/i.test(
                                         el.querySelector('[data-action="open-file"] p')?.textContent || '');
                    if (!isVideo && !isSubtitle && !isFolder) return;
                    var nameEl = el.querySelector('[data-action="open-file"] p, a[data-action="navigate"] p');
                    var name = nameEl ? (nameEl.textContent || '').trim() : '';
                    var href = el.querySelector('a[data-action="navigate"]')?.getAttribute('href') || '';
                    var code = href.match(/\\/d\\/([A-Za-z0-9_-]+)/)?.[1] || el.getAttribute('data-id');
                    result.push({name: name, id: el.getAttribute('data-id'), code: code, isFolder: isFolder});
                });
                // Never silently label page 1 a complete listing when the SPA paginates.
                var pagination = document.querySelector('#fm-pagination-top, #fm-pagination');
                var nextPage = pagination && pagination.querySelector('[data-action="page-next"]:not([disabled])');
                return nextPage ? 'pagination_required' : JSON.stringify(result);
            })();
            """
            
            self.sendCommand("Runtime.evaluate", params: ["expression": js, "returnByValue": true]) { [weak self] response in
                guard let self else {
                    Diag.log("[TRACE resolveGofileFilesCDP] Runtime.evaluate callback fired but self is nil — session was deallocated")
                    return
                }
                guard !finished, self.isState(.fetchingFiles) else {
                    Diag.log("[TRACE resolveGofileFilesCDP] Runtime.evaluate callback fired but state is no longer fetchingFiles — dropping silently, this is the bug if you see it")
                    return
                }
                
                let value = (response["result"] as? [String: Any])?["result"] as? [String: Any]
                let raw = value?["value"] as? String ?? ""
                Diag.log("[DEBUG resolveGofileFilesCDP] attempt=\(attempts) raw=\(raw)")
                
                if raw == "wait" && attempts < maxAttempts {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { tryJS() }
                    return
                }

                if raw == "api_unavailable" {
                    self.setState(.idle)
                    print("Gofile API unavailable (page is showing an error message) — empty list does not mean no files")
                    finishLegacy([], "Gofile API is currently unavailable, please try again later")
                    return
                }

                if raw == "wait" {
                    // The shared-link page may be delayed by guest-account boot or a failed
                    // /contents call. Capture a bounded diagnostic, not an invented cause.
                    let diagnosticJS = """
                    (function() {
                        var root = document.querySelector('#fm-root');
                        return JSON.stringify({
                            url: location.origin + location.pathname,
                            title: document.title,
                            state: document.readyState,
                            root: !!root,
                            rows: document.querySelectorAll('#fm-list .fm-row[data-id]').length,
                            text: (document.body?.innerText || '').slice(0, 700)
                        });
                    })();
                    """
                    self.sendCommand("Runtime.evaluate", params: ["expression": diagnosticJS, "returnByValue": true]) { diagnosticResponse in
                        let result = (diagnosticResponse["result"] as? [String: Any])?["result"] as? [String: Any]
                        let detail = result?["value"] as? String ?? "no page snapshot"
                        guard !finished else { return }
                        Diag.log("[Gofile listing timeout] \(detail)")
                        self.setState(.idle)
                        print("Gofile page did not show file list within 32 seconds (see gor_direct.log)")
                        finishLegacy([], "Gofile page did not load as expected, please try again later")
                    }
                    return
                }

                if raw == "not_found" {
                    self.setState(.idle)
                    finishLegacy([], "Gofile says this link could not be found")
                    return
                }
                
                if raw == "pagination_required" || raw == "access_denied" {
                    self.setState(.idle)
                    finishLegacy([], raw == "pagination_required"
                        ? "Gofile folder has more than one page and the page-by-page listing failed: \(primaryError ?? "no reason recorded")"
                        : "Gofile folder requires access or a password")
                    return
                }

                self.setState(.idle)
                
                guard let data = raw.data(using: .utf8),
                      let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]]
                else {
                    Diag.log("[DEBUG resolveGofileFilesCDP] JSON parse failed, raw=\(raw)")
                    finishLegacy([], "Gofile DOM returned an unreadable listing"); return
                }
                
                let files = arr.compactMap { dict -> ArchiveFile? in
                    guard let name = dict["name"] as? String, !name.isEmpty,
                          let id = dict["id"] as? String, !id.isEmpty
                    else { return nil }
                    let isFolder = dict["isFolder"] as? Bool ?? false
                    let effectiveURL = isFolder ? "gofile-folder::\(dict["code"] as? String ?? id)" : url
                    return ArchiveFile(name: name, size: "", elementId: id, transferURL: effectiveURL, isFolder: isFolder, gofileFolderID: contentId)
                }
                CDPSession.gofileCache[contentId] = (files, Date())
                print("Gofile CDP: \(files.count) items found (\(files.filter { $0.isFolder }.count) folders, \(files.filter { !$0.isFolder && !$0.isGofileSubtitle }.count) videos, \(files.filter { $0.isGofileSubtitle }.count) subtitles) (cached)")
                finishLegacy(files, nil)
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { tryJS() }
        
        // Longer than the 2 + 15*2s readiness loop, so only a stalled CDP
        // evaluation reaches this hard stop. Do not silently report an empty folder.
        DispatchQueue.main.asyncAfter(deadline: .now() + 45.0) { [weak self] in
            guard let self, !finished, self.isState(.fetchingFiles) else { return }
            self.setState(.idle)
            Diag.log("[Gofile listing timeout] No CDP result in 45 seconds; check WebSocket/network")
            finishLegacy([], "Gofile page did not respond within 45 seconds")
        }
    }
    
    // MARK: - Google Drive
    
    func resolveDriveFolder(folderId: String, completion: @escaping ([[String: String]]) -> Void) {
        let cleanFolderId = folderId.components(separatedBy: "?").first ?? folderId
        print("🔍 Drive folder: \(cleanFolderId)")
        
        guard let url = URL(string: "https://drive.google.com/drive/folders/\(cleanFolderId)") else {
            completion([])
            return
        }
        
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7)", forHTTPHeaderField: "User-Agent")
        
        URLSession.shared.dataTask(with: request) { data, _, error in
            guard let data = data, let html = String(data: data, encoding: .utf8) else {
                DispatchQueue.main.async { completion([]) }
                return
            }
            
            var files: [[String: String]] = []
            
            if let ivdRange = html.range(of: "_DRIVE_ivd'] = '"),
               let ivdEnd = html[ivdRange.upperBound...].range(of: "';") {
                let ivdStr = String(html[ivdRange.upperBound..<ivdEnd.lowerBound])
                
                let decoded = ivdStr
                    .replacingOccurrences(of: "\\x5b", with: "[")
                    .replacingOccurrences(of: "\\x5d", with: "]")
                    .replacingOccurrences(of: "\\x22", with: "\"")
                    .replacingOccurrences(of: "\\u003d", with: "=")
                    .replacingOccurrences(of: "\\/", with: "/")
                
                if let pattern = try? NSRegularExpression(pattern: #"\["([A-Za-z0-9_-]{25,35})",\[[^\]]*\],"([^"]+\.(mp4|mkv|avi|webm|mov|ts|m2ts))""#) {
                    let matches = pattern.matches(in: decoded, range: NSRange(location: 0, length: decoded.utf16.count))
                    for match in matches {
                        let fileId = (decoded as NSString).substring(with: match.range(at: 1))
                        let fileName = (decoded as NSString).substring(with: match.range(at: 2))
                        files.append(["name": fileName, "id": fileId, "folder": "false"])
                    }
                }

                if let folderPattern = try? NSRegularExpression(pattern: #"\["([A-Za-z0-9_-]{25,35})",\[[^\]]*\],"([^"]+)",\s*"application/vnd\.google-apps\.folder""#) {
                    let folderMatches = folderPattern.matches(in: decoded, range: NSRange(location: 0, length: decoded.utf16.count))
                    for match in folderMatches {
                        let folderId = (decoded as NSString).substring(with: match.range(at: 1))
                        let folderName = (decoded as NSString).substring(with: match.range(at: 2))
                        if !files.contains(where: { $0["id"] == folderId }) {
                            files.append(["name": folderName, "id": folderId, "folder": "true"])
                        }
                    }
                }
            }
            
            if files.isEmpty, let pattern = try? NSRegularExpression(pattern: #"/file/d/([A-Za-z0-9_-]{25,35})"#) {
                let ns = html as NSString
                for match in pattern.matches(in: html, range: NSRange(location: 0, length: ns.length)) {
                    let fileId = ns.substring(with: match.range(at: 1))
                    if !files.contains(where: { $0["id"] == fileId }) {
                        files.append(["name": "Drive File", "id": fileId])
                    }
                }
            }
            
            print("📂 Drive folder: \(files.count) files")
            for f in files { print("   📄 \(f["name"] ?? "?") -> \(f["id"] ?? "?")") }
            DispatchQueue.main.async { completion(files) }
        }.resume()
    }
    
    func resolveDriveFileWithUUID(fileId: String, completion: @escaping (String?) -> Void) {
        let url = "https://drive.usercontent.google.com/download?export=download&id=\(fileId)"
        var req = URLRequest(url: URL(string: url)!)
        req.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7)", forHTTPHeaderField: "User-Agent")
        
        URLSession.shared.dataTask(with: req) { data, _, _ in
            guard let data = data, let html = String(data: data, encoding: .utf8) else {
                DispatchQueue.main.async { completion("\(ArchiveConfig.driveDownloadTemplate)\(fileId)") }
                return
            }
            
            if html.contains("Virus scan warning") {
                if let uuidRange = html.range(of: "name=\"uuid\" value=\""),
                   let uuidEnd = html[uuidRange.upperBound...].range(of: "\"") {
                    let uuid = String(html[uuidRange.upperBound..<uuidEnd.lowerBound])
                    let finalURL = "https://drive.usercontent.google.com/download?export=download&confirm=t&id=\(fileId)&uuid=\(uuid)"
                    print("🔗 Drive with uuid: \(finalURL)")
                    DispatchQueue.main.async { completion(finalURL) }
                } else {
                    DispatchQueue.main.async { completion("\(ArchiveConfig.driveDownloadTemplate)\(fileId)") }
                }
            } else {
                DispatchQueue.main.async { completion("\(ArchiveConfig.driveDownloadTemplate)\(fileId)") }
            }
        }.resume()
    }
    
    
    private var activeCaptureID: UUID?
    private func isCurrentCapture(_ id: UUID) -> Bool { activeCaptureID == id }

    // Preserve transport/cookie jar while invalidating only this capture's
    // timers, recursive polls, response callbacks and handlers.
    func cancelCapture(_ id: UUID) {
        dispatchPrecondition(condition: .onQueue(.main))
        guard activeCaptureID == id else { return }
        activeCaptureID = nil
        cleanupEventHandlers()
        sendCommand("Runtime.evaluate", params: ["expression": "window.__gorCaptureID = '';", "returnByValue": false])
        setState(.idle)
    }

    func captureSignedURL(transferURL url: String,
                          elementId: String,
                          captureID: UUID = UUID(),
                          completion: @escaping (String?) -> Void) {
        dispatchPrecondition(condition: .onQueue(.main))
        if let previous = activeCaptureID { cancelCapture(previous) }
        activeCaptureID = captureID
        Diag.log("🚨 [DEBUG] CDPSession.captureSignedURL ENTERED url=\(url) elementId=\(elementId)")
        setState(.capturingURL)
        
        guard let linkType = CDPSession.classifyURL(url) else {
            Diag.log("🚨 [DEBUG] captureSignedURL: classifyURL nil, bailing")
            completion(nil)
            return
        }
        Diag.log("🚨 [DEBUG] captureSignedURL: linkType=\(linkType)")
        
        switch linkType {
        case .gofileDirect(let signed):
            let parts = signed.components(separatedBy: "::")
            let token = parts.count > 2 ? parts[1] : ""
            let cdnURL = parts.count > 2 ? parts[2...].joined(separator: "::") : (parts.count > 1 ? parts[1] : "")
            setState(.idle)
            if cdnURL.isEmpty {
                completion(nil)
            } else if token.isEmpty {
                completion(cdnURL)
            } else {
                // Set gofile-play: the browser's own cookie jar and user agent for this store link, then one checked choice
                // (GofilePlayback). A browser that does not answer within 3 s leaves the account token cookie alone.
                let once: GofilePlayback.Once = GofilePlayback.Once()
                let begin: (String, String, String) -> Void = { jar, userAgent, source in
                    guard once.claim() else { return }
                    print("[gofile] play: \(source)")
                    GofilePlayback.choose(url: cdnURL, token: token, browserCookie: jar, browserUserAgent: userAgent) { signed in
                        completion(signed)
                    }
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                    begin("accountToken=\(token)", "", "the browser did not answer within 3 s; account token cookie only")
                }
                sendCommand("Network.getCookies", params: ["urls": [cdnURL]]) { [weak self] cookieResponse in
                    guard let self else { return }
                    let cookies: [[String: Any]] = (cookieResponse["result"] as? [String: Any])?["cookies"] as? [[String: Any]] ?? []
                    var pairs: [String] = []
                    for cookie in cookies {
                        guard let name = cookie["name"] as? String, let value = cookie["value"] as? String, !name.isEmpty else { continue }
                        let pair: String = "\(name)=\(value)"
                        guard GofilePlayback.safe(pair), !pair.contains(";") else { continue }
                        pairs.append(pair)
                    }
                    if !pairs.contains(where: { $0.hasPrefix("accountToken=") }) { pairs.append("accountToken=\(token)") }
                    let jar: String = pairs.joined(separator: "; ")
                    let count: Int = pairs.count
                    self.sendCommand("Runtime.evaluate", params: ["expression": "navigator.userAgent", "returnByValue": true]) { agentResponse in
                        let value: [String: Any] = (agentResponse["result"] as? [String: Any])?["result"] as? [String: Any] ?? [:]
                        let reported: String = value["value"] as? String ?? ""
                        let userAgent: String = GofilePlayback.safe(reported) ? reported : ""
                        begin(jar, userAgent, "browser cookie jar has \(count) cookie(s); browser user agent \(userAgent.isEmpty ? "not reported" : "read")")
                    }
                }
            }
            return
            
        case .gofile:
            break

        case .gofileFolder:
            Diag.log("🚨 [DEBUG] captureSignedURL: .gofileFolder — not downloadable; returning nil")
            setState(.idle)
            completion(nil)
            return
            
        case .googleDriveFile(let fileId):
            resolveDriveFileWithUUID(fileId: fileId) { finalURL in
                guard self.isCurrentCapture(captureID) else { return }
                self.setState(.idle)
                completion(finalURL)
            }
            return
            
        case .googleDriveFolder:
            setState(.idle)
            completion(elementId)
            return
            
        case .transferItFolder(let shareURL, _):
            let shareID = shareURL.components(separatedBy: "::").last?.components(separatedBy: "/t/").last?.components(separatedBy: "/").first ?? ""
            guard !shareID.isEmpty, elementId.count == 8 else { break }
            captureTransferItURL(shareID: shareID, elementId: elementId, captureID: captureID, completion: completion)
            return

        case .transferIt:
            let shareURL = url
            let shareID = shareURL.components(separatedBy: "/t/").last?.components(separatedBy: "/").first ?? ""
            guard !shareID.isEmpty, elementId.count == 8 else { break }

            sendCommand("Page.navigate", params: ["url": shareURL])
            DispatchQueue.main.asyncAfter(deadline: .now() + ArchiveConfig.pageSettleDelay) { [weak self] in
                guard let self, self.isCurrentCapture(captureID) else { return }
                guard self.isState(.capturingURL) else { return }
                self.sendCommand("Runtime.evaluate", params: [
                    "expression": "document.querySelector('.js-view-content')?.click()"
                ])
                self.waitForMd(attemptsLeft: 20, captureID: captureID) { [weak self] ready in
                    guard let self, self.isCurrentCapture(captureID) else { return }
                    guard self.isState(.capturingURL) else { return }
                    if ready {
                        self.captureTransferItURL(shareID: shareID, elementId: elementId, captureID: captureID, completion: completion)
                    } else {
                        print("⚠️ Transfer.it: M.d never populated")
                        self.setState(.idle)
                        DispatchQueue.main.async { completion(nil) }
                    }
                }
            }
            return

        case .megaFolder(let shareURL, _):
            // The megajs relay resolves the share, node keys and CDN URL from
            // the link itself - no in-page "g" XHR, no CDP capture. Hand the
            // share URL straight through; the file handle travels in
            // ArchiveFile.nodeKey ("<handle>:<b64>") from the M.d scrape.
            Diag.log("[TRACE captureSignedURL] .megaFolder - relay resolves, passing share URL through")
            setState(.idle)
            DispatchQueue.main.async { completion(shareURL) }
            return

        case .mega, .megaFile:
            // Root folder link or single-file link: the link is all the relay
            // needs (megajs reads the key from the #fragment).
            Diag.log("[TRACE captureSignedURL] .mega/.megaFile - relay resolves, passing link through")
            setState(.idle)
            DispatchQueue.main.async { completion(url) }
            return
            
        case .pixeldrain:
            setState(.idle)
            completion(url)
            return

        case .archiveOrgProfile, .archiveOrgItem:
            setState(.idle)
            completion(url)
            return
        }
        
        var captured = false
        let captureLock = NSLock()
        // Several event handlers, main-thread click retries, and the timeout
        // all race to fire completion once. The lock alone didn't help while
        // half the touch points bypassed it - route every access through
        // these two.
        func claimCapture() -> Bool {
            guard self.isCurrentCapture(captureID) else { return false }
            captureLock.lock()
            defer { captureLock.unlock() }
            if captured { return false }
            captured = true
            return true
        }
        func isCaptured() -> Bool {
            captureLock.lock()
            defer { captureLock.unlock() }
            return captured
        }

        if url.contains("gofile.io") {
            sendCommand("Fetch.enable", params: [
                "patterns": [["urlPattern": "*gofile.io/download/*", "requestStage": "Request"]]
            ])

            eventHandlers["Fetch.requestPaused"] = { [weak self] params in
                guard let self, self.isCurrentCapture(captureID) else { return }
                guard let requestId = params["requestId"] as? String else { return }

                captureLock.lock()
                let alreadyCaptured = captured
                captureLock.unlock()

                guard !alreadyCaptured else {
                    self.sendCommand("Fetch.failRequest", params: ["requestId": requestId, "errorReason": "Aborted"])
                    return
                }

                guard let requestInfo = params["request"] as? [String: Any],
                      let reqUrl = requestInfo["url"] as? String,
                      reqUrl.contains("gofile.io/download/"), !reqUrl.contains("/thumb_")
                else {
                    self.sendCommand("Fetch.continueRequest", params: ["requestId": requestId])
                    return
                }

                guard claimCapture() else {
                    self.sendCommand("Fetch.failRequest", params: ["requestId": requestId, "errorReason": "Aborted"])
                    return
                }

                // Cookies are attached by Chrome and need not appear in request.headers.
                // Query the cookie jar for the storage hostname before handing the URL to mpv.
                self.sendCommand("Network.getCookies", params: ["urls": [reqUrl]]) { response in
                    guard self.isCurrentCapture(captureID) else { return }
                    let cookies = (response["result"] as? [String: Any])?["cookies"] as? [[String: Any]] ?? []
                    let cookieValue = cookies.compactMap { cookie -> String? in
                        guard let name = cookie["name"] as? String,
                              let value = cookie["value"] as? String else { return nil }
                        return "\(name)=\(value)"
                    }.joined(separator: "; ")
                    self.setState(.idle)
                    self.cleanupEventHandlers()
                    self.sendCommand("Fetch.failRequest", params: ["requestId": requestId, "errorReason": "Aborted"])
                    let finalURL = cookieValue.isEmpty ? reqUrl : "\(reqUrl)|cookie=\(cookieValue)"
                    print("🔗 Gofile intercepted before download: \(reqUrl.prefix(120)) hasCookie=\(!cookieValue.isEmpty)")
                    DispatchQueue.main.async { completion(finalURL) }
                }
            }
        }
        
        let urlHandler: ([String: Any]) -> Void = { [weak self] params in
            guard let self, self.isCurrentCapture(captureID) else { return }
            captureLock.lock()
            defer { captureLock.unlock() }
            guard !captured else { return }
            let capturedURL = (params["request"] as? [String: Any])?["url"] as? String
                   ?? (params["response"] as? [String: Any])?["url"] as? String
                   ?? ""
            if capturedURL.contains("mega.co.nz/dl/") && capturedURL.count > 80 {
                captured = true
                self.setState(.idle)
                self.cleanupEventHandlers()
                DispatchQueue.main.async { completion(capturedURL) }
            }
        }
        
        if !url.contains("gofile.io") {
            eventHandlers["Network.requestWillBeSent"] = urlHandler
            eventHandlers["Network.responseReceived"] = urlHandler
        }
        
        if !url.contains("gofile.io") {
            eventHandlers["Browser.downloadWillBegin"] = { [weak self] params in
                guard let self, self.isCurrentCapture(captureID) else { return }
                if let downloadUrl = params["url"] as? String,
                   !downloadUrl.contains("/thumb_") {
                    guard claimCapture() else { return }
                    self.setState(.idle)
                    self.cleanupEventHandlers()
                    DispatchQueue.main.async { completion(downloadUrl) }
                }
            }
            
            eventHandlers["Page.frameRequestedNavigation"] = { [weak self] params in
                guard let self, self.isCurrentCapture(captureID) else { return }
                if let url = params["url"] as? String,
                   !url.contains("/thumb_") {
                    guard claimCapture() else { return }
                    self.sendCommand("Network.getCookies", params: ["urls": [url]]) { response in
                    guard self.isCurrentCapture(captureID) else { return }
                        let cookies = (response["result"] as? [String: Any])?["cookies"] as? [[String: Any]] ?? []
                        let cookieStr = cookies.compactMap { c -> String? in
                            guard let name = c["name"] as? String, let value = c["value"] as? String else { return nil }
                            return "\(name)=\(value)"
                        }.joined(separator: "; ")
                        self.setState(.idle)
                        self.cleanupEventHandlers()
                        let finalURL = cookieStr.isEmpty ? url : "\(url)|cookie=\(cookieStr)"
                        print("🔗 Captured via frameRequestedNavigation: \(finalURL)")
                        DispatchQueue.main.async { completion(finalURL) }
                    }
                }
            }
            
            eventHandlers["Target.targetCreated"] = { [weak self] params in
                guard let self, self.isCurrentCapture(captureID) else { return }
                if let targetInfo = params["targetInfo"] as? [String: Any],
                   let url = targetInfo["url"] as? String,
                   !url.contains("/thumb_") {
                    guard claimCapture() else { return }
                    self.setState(.idle)
                    self.cleanupEventHandlers()
                    print("🔗 Captured via targetCreated: \(url)")
                    DispatchQueue.main.async { completion(url) }
                }
            }
        }
        
        sendCommand("Page.navigate", params: ["url": url])
        
        if url.contains("gofile.io") {
            let delays: [TimeInterval] = [3, 4, 4, 4]

            func attemptClick(_ index: Int) {
                guard index < delays.count else { return }
                let delay = delays[index]
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                    guard let self, self.isCurrentCapture(captureID) else { return }
                    guard self.isState(.capturingURL), !isCaptured() else { return }

                    let js = """
                    (function() {
                        var el = Array.from(document.querySelectorAll('#fm-list .fm-row[data-id]'))
                            .find(function(row) { return row.getAttribute('data-id') === "\(elementId)"; });
                        if (!el) return 'el_not_found';
                        var btn = el.querySelector('button[data-action="download"]');
                        if (!btn) return 'btn_not_found';
                        btn.click();
                        return 'clicked';
                    })();
                    """

                    self.sendCommand("Runtime.evaluate", params: ["expression": js, "returnByValue": true]) { [weak self] response in
                        guard let self, self.isCurrentCapture(captureID) else { return }
                        guard self.isState(.capturingURL), !isCaptured() else { return }
                        let value = (response["result"] as? [String: Any])?["result"] as? [String: Any]
                        let result = value?["value"] as? String ?? "?"
                        Diag.log("🔍 [DEBUG t=\(Int(delay))s attempt=\(index + 1)/\(delays.count)] Gofile click result: \(result)")

                        if result == "clicked" {
                            return
                        }

                        attemptClick(index + 1)
                    }
                }
            }

            attemptClick(0)
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + ArchiveConfig.pageSettleDelay) { [weak self] in
                guard let self, self.isCurrentCapture(captureID) else { return }
                guard self.isState(.capturingURL), !isCaptured() else { return }

                self.sendCommand("Runtime.evaluate", params: [
                    "expression": "document.querySelector('.js-view-content')?.click()"
                ])

                let js = """
                (function() {
                    window.__gorCaptureID = '\(captureID.uuidString)';
                    var tries = 0;
                    var interval = setInterval(function() {
                        if (window.__gorCaptureID !== '\(captureID.uuidString)') { clearInterval(interval); return; }
                        var el = document.getElementById('\(elementId)');
                        if (el) {
                            var btn = el.querySelector('button.js-download')
                                   || el.querySelector('button[class*="download"]')
                                   || el.querySelector('button');
                            if (btn) {
                                btn.click();
                                clearInterval(interval);
                                return;
                            }
                        }
                        tries++;
                        if (tries > 30) clearInterval(interval);
                    }, 300);
                })();
                """

                self.sendCommand("Runtime.evaluate", params: ["expression": js, "returnByValue": true]) { response in
                    guard self.isCurrentCapture(captureID) else { return }
                    let value = (response["result"] as? [String: Any])?["result"] as? [String: Any]
                    let result = value?["value"] as? String ?? "?"
                    Diag.log("🔍 Stream click result: \(result)")
                }
            }
        }

        let effectiveTimeout: TimeInterval = url.contains("gofile.io") ? 25.0 : ArchiveConfig.urlCaptureTimeout

        DispatchQueue.main.asyncAfter(deadline: .now() + effectiveTimeout) { [weak self] in
            guard let self, self.isCurrentCapture(captureID) else { return }
            guard claimCapture() else { return }
            self.setState(.idle)
            self.cleanupEventHandlers()
            print("⚠️ URL capture timeout (after \(Int(effectiveTimeout))s)")
            completion(nil)
        }
    }
    
    private func waitForMd(attemptsLeft: Int, captureID: UUID, completion: @escaping (Bool) -> Void) {
        guard isCurrentCapture(captureID) else { return }
        let js = "typeof M !== 'undefined' && M.d && Object.keys(M.d).length > 0 ? 'ready' : 'wait'"
        sendCommand("Runtime.evaluate", params: ["expression": js, "returnByValue": true]) { [weak self] response in
            guard let self, self.isCurrentCapture(captureID) else { return }
            let val = (response["result"] as? [String: Any]).flatMap { $0["result"] as? [String: Any] }.flatMap { $0["value"] as? String } ?? "wait"
            if val == "ready" {
                completion(true)
            } else if attemptsLeft > 0 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                    guard let self, self.isCurrentCapture(captureID) else { return }
                    self.waitForMd(attemptsLeft: attemptsLeft - 1, captureID: captureID, completion: completion)
                }
            } else {
                completion(false)
            }
        }
    }

    private func captureTransferItURL(shareID: String,
                                      elementId: String,
                                      captureID: UUID,
                                      xhrAttemptsLeft: Int = 4,
                                      completion: @escaping (String?) -> Void) {
        guard isCurrentCapture(captureID) else { return }
        sendCommand("Runtime.evaluate", params: ["expression": "delete window['__xhrCDN_\(captureID.uuidString)'];", "returnByValue": false])

        let xhrJS = """
        (function() {
            window['__xhrCDN_\(captureID.uuidString)'] = '';
            var xhr = new XMLHttpRequest();
            xhr.open('GET', 'https://bt7.api.mega.co.nz/cs/g?x=\(shareID)&n=\(elementId)&fn=x', true);
            xhr.onreadystatechange = function() {
                if (xhr.readyState >= 2 && xhr.responseURL && xhr.responseURL.length > 0) {
                    window['__xhrCDN_\(captureID.uuidString)'] = xhr.responseURL;
                    xhr.abort();
                }
            };
            xhr.send();
        })();
        'sent';
        """
        sendCommand("Runtime.evaluate", params: ["expression": xhrJS, "returnByValue": true]) { [weak self] _ in
            guard let self, self.isCurrentCapture(captureID) else { return }
            self.pollXhrCDN(attemptsLeft: 15, captureID: captureID) { [weak self] val in
                guard let self, self.isCurrentCapture(captureID) else { return }
                if let val, val.contains("userstorage") {
                    print("🔗 Transfer.it XHR CDN: \(val.prefix(2222))...")
                    self.setState(.idle)
                    self.cleanupEventHandlers()
                    DispatchQueue.main.async { completion(val) }
                } else if xhrAttemptsLeft > 0 {
                    print("⚠️ Transfer.it XHR empty, retrying (\(xhrAttemptsLeft) left)…")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                        guard let self, self.isCurrentCapture(captureID) else { return }
                        self.captureTransferItURL(shareID: shareID, elementId: elementId,
                                                   captureID: captureID, xhrAttemptsLeft: xhrAttemptsLeft - 1,
                                                   completion: completion)
                    }
                } else {
                    print("⚠️ Transfer.it XHR exhausted")
                    self.setState(.idle)
                    self.cleanupEventHandlers()
                    DispatchQueue.main.async { completion(nil) }
                }
            }
        }
    }

    private func pollXhrCDN(attemptsLeft: Int, captureID: UUID, completion: @escaping (String?) -> Void) {
        guard isCurrentCapture(captureID) else { return }
        sendCommand("Runtime.evaluate", params: ["expression": "window['__xhrCDN_\(captureID.uuidString)'] || ''", "returnByValue": true]) { [weak self] response in
            guard let self, self.isCurrentCapture(captureID) else { return }
            let val = (response["result"] as? [String: Any]).flatMap { $0["result"] as? [String: Any] }.flatMap { $0["value"] as? String } ?? ""
            if !val.isEmpty {
                completion(val)
            } else if attemptsLeft > 0 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                    guard let self, self.isCurrentCapture(captureID) else { return }
                    self.pollXhrCDN(attemptsLeft: attemptsLeft - 1, captureID: captureID, completion: completion)
                }
            } else {
                completion(nil)
            }
        }
    }

    private func cleanupEventHandlers() {
        eventHandlers.removeValue(forKey: "Network.requestWillBeSent")
        eventHandlers.removeValue(forKey: "Network.responseReceived")
        eventHandlers.removeValue(forKey: "Page.loadEventFired")
        eventHandlers.removeValue(forKey: "Page.frameStoppedLoading")
        eventHandlers.removeValue(forKey: "Browser.downloadWillBegin")
        eventHandlers.removeValue(forKey: "Page.frameRequestedNavigation")
        eventHandlers.removeValue(forKey: "Target.targetCreated")
        if eventHandlers.removeValue(forKey: "Fetch.requestPaused") != nil {
            sendCommand("Fetch.disable")
        }
    }
    
    func terminate() {
        retireCaptureTransport()
    }
}

// MARK: - TransferTicketContext.swift

// Main-queue-only metadata, bound to the exact captured CDN URL. Contains no
// passwords/cookies; protected transfers keep their original captured ticket.
enum TransferTicketContext {
    private static var tickets: [String: (share: String, node: String)] = [:]

    static func remember(url: String?, shareURL: String, node: String) {
        dispatchPrecondition(condition: .onQueue(.main))
        guard let url, let parts = URLComponents(string: shareURL),
              parts.scheme == "https", parts.host?.lowercased() == "transfer.it",
              parts.path.hasPrefix("/t/"),
              let share = parts.path.split(separator: "/").last,
              share.range(of: "^[A-Za-z0-9_-]{8,64}$", options: .regularExpression) != nil,
              node.range(of: "^[A-Za-z0-9_-]{8}$", options: .regularExpression) != nil else { return }
        if tickets.count > 32 { tickets.removeAll() }
        tickets[url] = (String(share), node)
    }

    static func lookup(_ url: String) -> (share: String, node: String)? {
        dispatchPrecondition(condition: .onQueue(.main))
        return tickets[url]
    }
}

// Exact relay identity is registered only by the transfer.it launch path.
// No localhost-port guessing: ordinary MEGA and local/magnet sources bypass it.
enum TransferProbeAdmission {
    private static let lock = NSLock()
    private static var source: String?
    private static var forward = 0.0
    private static var stalled = true
    private static var updated = 0.0
    private static var sampleStamp: String?
    static let minimumForward = 15.0

    static func configure(_ path: String?) {
        lock.lock(); defer { lock.unlock() }
        source = path; forward = 0; stalled = true; updated = 0; sampleStamp = nil
    }
    static func markerCommand(_ path: String?) -> String {
        let data = try! JSONSerialization.data(withJSONObject: ["command": ["set_property", "user-data/gor-transfer-source", path ?? ""]])
        return String(decoding: data, as: UTF8.self)
    }
    static func isSource(_ path: String) -> Bool {
        lock.lock(); defer { lock.unlock() }; return source != nil && source == path
    }
    static func update(path: String, seconds: Double?, pausedForCache: Bool?, stamp: String? = nil) {
        lock.lock(); defer { lock.unlock() }
        guard source == path else { return }
        if let stamp, stamp == sampleStamp { if pausedForCache == true { stalled = true }; return }
        sampleStamp = stamp
        forward = seconds ?? 0; stalled = pausedForCache != false
        updated = ProcessInfo.processInfo.systemUptime
    }
    static func admits(_ path: String) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard source != nil, source == path else { return true }
        return updated > 0 && ProcessInfo.processInfo.systemUptime - updated < 3 &&
            forward.isFinite && forward >= minimumForward && !stalled
    }
    // At most six seconds decoded per open, never a whole-film filter scan.
    // Keep at most 96 MiB of batch output (or one existing-size frame).
    static func cropBatch(_ positions: [Double], index: Int, frameBytes: Int) -> [Double] {
        guard positions.indices.contains(index), frameBytes > 0 else { return [] }
        let first = positions[index], cap = max(1, min(3, 96 * 1024 * 1024 / frameBytes))
        return Array(positions[index...].prefix(cap).prefix { $0 - first <= 6 })
    }
    static func cropSelection(_ times: [Double]) -> String {
        guard let first = times.first else { return "0" }
        return times.enumerated().map { i, t in
            "gte(t,\(String(format: "%.9f", locale: Locale(identifier: "en_US_POSIX"), t - first)))*lt(selected_n,\(i + 1))"
        }.joined(separator: "+")
    }

}
