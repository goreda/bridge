// Export/UI.swift
// Export station (199eh, 199ek). Pure move by concept from: ExportPanel.swift, ExportMenu.swift, ExportStartAssembly.swift, ExportAsSeenAction.swift, ExportHeadlessDriver.swift.
// Bodies unchanged; one // MARK: - per origin file. Only `import` lines were hoisted and deduplicated.

import Foundation
import AppKit
import GorAVCore
import CryptoKit
import AVFoundation

// MARK: - ExportPanel.swift
// Picture/ExportPanel.swift
// Uses: none
// Engine: none
// Merged (199ee, pure concatenation, bodies unchanged) from: ExportPanelModel.swift, ExportPanelGate.swift, ExportAsSeenPreflight.swift, ExportSnapshotAdapter.swift

// MARK: - ExportPanelModel.swift
// Picture/ExportPanelModel.swift
// The text and button state of the Export As Seen panel, from a preflight result and the encoder state.
// Uses: none
// Engine: none

public enum ExportEncoderState: Equatable {
    case notConnected
    case failed(String)
    case ready
}

public struct ExportPanelModel: Equatable {
    public let title = "Export As Seen"
    public let lines: [String]
    /// True only for a planned job whose capability state is start-capable. Nothing starts without both.
    public let startEnabled: Bool
    public let startTitle: String

    public init(result: ExportPreflightResult, capability: ExportCapability) {
        var l: [String] = []
        if let j = result.job {
            l.append("Plan: \(j.profile.codec.rawValue) \(Self.qualityText(j.profile.quality)) -> .\(j.mux.ext), \(j.raster.w)x\(j.raster.h)")
            l.append("Output: \(j.output.final)")
            l.append("Size: CRF alone sets quality (no rate or size cap); the run needs \(ExportBudget.diskFloorBytes) B free and stops if the disk drops below that")
            l += j.notes
        } else if let r = result.refusal {
            l.append("No export plan: \(r)")
            if case .incompleteLook(let why) = r, why.contains("no provider declaration") {
                l.append("This app predates the render provider build; update or reinstall gor, then export again.")
            }
        }
        if !result.missing.isEmpty { l.append("Not available yet: " + result.missing.joined(separator: "; ")) }
        // The capability state is shown exactly as the seam reports it (ruling 2026-11-26: the real state,
        // never a "ready" impression): each absent leg with its reason, in the panel's existing list style.
        let absent = capability.absentLegs
        if !absent.isEmpty { l.append("Not ready: " + absent.map { "\($0.name) (\($0.reason))" }.joined(separator: "; ")) }
        if !capability.startCapable { l.append("Nothing is written and no export is running.") }
        lines = l
        startEnabled = result.job != nil && capability.startCapable
        startTitle = capability.startCapable ? "Export" : "Export (not ready)"
    }

    static func qualityText(_ q: ExportQuality) -> String {
        if case .crf(let c) = q { return "CRF \(c)" }
        return "gor quality"
    }
}

// MARK: - ExportPanelGate.swift
// Picture/ExportPanelGate.swift
// Allows one Export As Seen panel at a time.
// Uses: none
// Engine: none

public final class ExportPanelGate {
    public private(set) var isOpen = false
    public init() {}
    /// False when a panel is already open: the second action does nothing.
    public func begin() -> Bool {
        if isOpen { return false }
        isOpen = true
        return true
    }
    public func end() { isOpen = false }
}

// MARK: - ExportAsSeenPreflight.swift
// Picture/ExportAsSeenPreflight.swift
// Turns the running app's current media and look into an export plan or a typed refusal, writing nothing.
// Uses: none
// Engine: none

public struct ExportPreflightResult {
    public var job: ExportJob?
    public var refusal: ExportRefusal?
    /// Inputs that are not available yet, in plain words. Listed even when the first refusal is something else.
    public var missing: [String]
    /// The /6 capture the job was planned from: raster tuple, load receipt, producer-run flag and the accepted
    /// identity the receipt was bound to through the host request epoch. nil until a capture succeeds; never a default.
    public var capture: ExportLookCapture?
}

public enum ExportAsSeenPreflight {
    /// Frame, probe and temp artifacts are not measured or bounded yet. The figure passed to the plan is 0 only so the plan can
    /// compute the output-file part; it is NOT a disk-safety statement and must never be shown as one.
    public static let artifactBytesUnbounded: Int64 = 0
    public static let captureDeadlineSeconds: Double = 5

    public static func run(adapter: ExportSnapshotAdapter, profile: ExportProfile = ExportProfile(), onColourEvidence: ((ExportColourEvidence) -> Void)? = nil) -> ExportPreflightResult {
        var missing: [String] = []
        func fail(_ r: ExportRefusal) -> ExportPreflightResult { ExportPreflightResult(job: nil, refusal: r, missing: missing, capture: nil) }
        // 1. cheap checks first: nothing costly starts on a missing, remote or unreadable source
        guard let facts = adapter.mediaFacts() else { missing.append("playing media"); return fail(.noMedia) }
        let path = facts.path
        guard adapter.isLocalFile(path) else { return fail(.sourceNotLocal) }
        guard let info = adapter.fileIdentity(path) else { return fail(.invalidSource("file size and time")) }
        // no generation counter = no proof of the same playback: refuse before anything costly starts
        guard let generation = adapter.playerGeneration() else {
            missing.append("player load generation"); missing.append("measured stream sizes of the source file"); missing.append("Photon look snapshot")
            return fail(.invalidSource("player load generation"))
        }
        // The expected encode raster is the preflight/plan fit() result on the same display dims the plan will use -
        // computed BEFORE the capture so the scripts can be held to it (request a7/a8). It is the fit() output, never
        // the raw display/window dims, and the plan's raster is verified against it before a job is returned.
        guard facts.displayWidth.isFinite, facts.displayHeight.isFinite, facts.displayWidth >= 1, facts.displayHeight >= 1,
              facts.displayWidth <= Double(ExportLimits.maxDimension), facts.displayHeight <= Double(ExportLimits.maxDimension) else { return fail(.invalidRaster) }
        let displayW = Int(facts.displayWidth.rounded()), displayH = Int(facts.displayHeight.rounded())
        var expectedRaster: PhotonEncodeRaster
        do {
            let f = try ExportFitBox.fit(width: displayW, height: displayH, resolution: profile.resolution)
            expectedRaster = PhotonEncodeRaster(width: f.w, height: f.h)
        } catch let e as ExportRefusal { return fail(e) } catch { return fail(.invalidRaster) }
        // 2. capture, bounded
        var inventory: [ExportSourceStream]?
        var inventoryError: ExportRefusal?
        do {
            inventory = try adapter.streamInventory(for: path)
            if inventory == nil { missing.append("measured stream sizes of the source file") }
        } catch let e as InventoryRefusal {
            // Typed measurement outcomes map to their own preflight refusals, never into one nil (design ruling, 2026-11-26).
            switch e {
            case .sourceChanged: inventoryError = .inventorySourceChanged(path)
            case .probeUnavailable: inventoryError = .inventoryProbeUnavailable(path)
            case .deadlineExceeded: inventoryError = .inventoryDeadline(path)
            case .cancelled: inventoryError = .inventoryCancelled(path)
            default: inventoryError = .inventoryMeasurementFailed(String(describing: e))
            }
            missing.append("measured stream sizes of the source file")
        } catch {
            inventoryError = .inventoryMeasurementFailed(String(describing: error))
            missing.append("measured stream sizes of the source file")
        }
        var captured: ExportLookCapture?
        var lookError: ExportRefusal?
        // The photon scripts are adaptive (grain auto strength rewrites glsl-shader-opts, chrome bumps _rev): a single capture can land
        // mid-update and refuse "changed while hashing" (owner runs 2026-11-29, no input). Up to 3 tries, 0.4 s apart; a refusal that persists is reported.
        for attempt in 0..<3 {
            do { captured = try adapter.lookSnapshot(for: path, deadlineSeconds: captureDeadlineSeconds, expectedEncodeRaster: expectedRaster); lookError = nil; break } catch {
                lookError = (error as? ExportRefusal) ?? .incompleteLook("look snapshot could not be captured")
                if attempt < 2 { Thread.sleep(forTimeInterval: 0.4) }
            }
        }
        if captured == nil { missing.append("Photon look snapshot") }
        // 3D (owner 2026-12-01 16:53): a stereo look encodes the stereo frame (ExportMpvLook.stereoFactor), and the scripts are held to the raster the
        // plan commits to. The first capture only shows that the look is stereo, so one more capture is taken with the stereo raster.
        if let first = captured {
            let sf = ExportMpvLook.stereoFactor(look: first.look)
            if sf.w != 1 || sf.h != 1 {
                expectedRaster = PhotonEncodeRaster(width: expectedRaster.width * sf.w, height: expectedRaster.height * sf.h)
                captured = nil
                for attempt in 0..<3 {
                    do { captured = try adapter.lookSnapshot(for: path, deadlineSeconds: captureDeadlineSeconds, expectedEncodeRaster: expectedRaster); lookError = nil; break } catch {
                        lookError = (error as? ExportRefusal) ?? .incompleteLook("3D look snapshot could not be captured")
                        if attempt < 2 { Thread.sleep(forTimeInterval: 0.4) }
                    }
                }
                if captured == nil { missing.append("Photon look snapshot at the 3D frame \(expectedRaster.width)x\(expectedRaster.height)") }
            }
        }

        // 3. same source before and after: path, file identity and playback generation. Each leg is named, so the panel says which one moved.
        guard let after = adapter.mediaFacts() else { missing.append("playing media after the capture"); return fail(.mediaChangedDuringCapture) }
        guard after.path == path else { missing.append("same media path after the capture (now \(after.path))"); return fail(.mediaChangedDuringCapture) }
        guard let infoAfter = adapter.fileIdentity(path), infoAfter == info else { missing.append("same file identity after the capture (size, mtime or inode moved)"); return fail(.mediaChangedDuringCapture) }
        guard adapter.playerGeneration() == generation else { missing.append("same player load generation after the capture (a load or reload landed)"); return fail(.mediaChangedDuringCapture) }
        guard let streams = inventory else { return fail(inventoryError ?? .streamSizeUnresolved("inventory")) }
        guard let capture = captured else { return fail(lookError ?? .incompleteLook("no look")) }
        guard capture.mediaPath == path else { missing.append("look captured for the playing path (captured \(capture.mediaPath))"); return fail(.mediaChangedDuringCapture) }
        
        let look = capture.look
        guard let free = adapter.freeBytes(near: path) else { return fail(.invalidFreeBytes(-1)) }
        let source = ExportSource(path: path, bytes: info.bytes, mtimeNs: info.mtimeNs, durationSeconds: facts.durationSeconds,
                                  width: displayW, height: displayH, isLocal: true,
                                  streams: streams)
        // The colour plan is computed from the adapter's probe evidence, captured under the
        // same load-generation fence as the look. Unknown evidence is a typed missing input: it is
        // listed and no plan is made - never defaulted, never a route toggle.
        guard var evidence = adapter.colourEvidence(for: path) else {
            missing.append("colour probe evidence for the colour plan")
            return fail(.incompleteLook("colour probe evidence for the colour plan is not available"))
        }
        // The probe epoch must bind to the look capture's accepted-load epoch: an unknown
        // epoch on either side, or a mismatch, is a typed refusal - never a stamped box epoch.
        guard evidence.epochBound(toSession: capture.acceptedIdentity?.session,
                                  opening: capture.acceptedIdentity?.opening) else {
            // Per-leg reasons, so the panel names the real missing link instead of the bare refusal:
            if evidence.loadEpoch == nil {
                missing.append("colour probe load epoch (the owner snapshot moved, the receipt run id was absent or mismatched, or a reconnect/reopen landed during the probe)")
            }
            if capture.acceptedIdentity == nil {
                missing.append("look capture's accepted-load identity (no accepted load + producer receipt pair at capture time)")
            }
            if let probeEpoch = evidence.loadEpoch, let accepted = capture.acceptedIdentity,
               probeEpoch.session != accepted.session || probeEpoch.opening != accepted.opening {
                missing.append("a load between the look capture and the colour probe (session/opening mismatch)")
            }
            missing.append("colour probe bound to the look's accepted load epoch")
            return fail(.incompleteLook("colour probe is not bound to the look's accepted load epoch"))
        }
        if evidence.decodedSignal == nil { missing.append("decoded source colour probe") }
        // The colour probe can block like the look capture: re-verify the same playback after it.
        // Path, file identity and generation must be unchanged, or an old look and new colour mix.
        guard adapter.playerGeneration() == generation,
              let afterColour = adapter.mediaFacts(), afterColour.path == path,
              let infoAfterColour = adapter.fileIdentity(path), infoAfterColour == info else { return fail(.mediaChangedDuringCapture) }
        // One transfer decision (ExportColourEvidence.transferVerdict): the ffprobe tag of the source video stream decides.
        let tags = Set(streams.filter { $0.kind == .video }.compactMap { $0.colorTransferTag })
        let sourceTag: String? = tags.count == 1 ? tags.first : nil
        evidence.decodedSignal?.sourceTag = sourceTag
        let tagVerdict = ExportColourEvidence.transferVerdict(sourceTag: sourceTag, mpvTRC: evidence.decodedSignal?.transfer)
        if case .refused(let why) = tagVerdict {
            return fail(.invalidSource(why))
        }
        onColourEvidence?(evidence)   // the final colour evidence (transfer verdict passed): the panel colour row logs it
        // 199el item 2: the render statement's producer is the export renderer (ENCODE item 1), planned
        // pure from the look and the source tag verdict; nil = the renderer made no statement for this job.
        guard case .kind(let tagKind) = tagVerdict else { return fail(.incompleteLook("renderer not started")) }
        guard let statement = ExportMpvLook.plannedStatement(look: look, sourceVerdict: tagKind) else {
            return fail(.incompleteLook("renderer not started"))
        }
        let colour: ColorPlan
        do {
            colour = try ExportColorWiring.planColor(source: source, snapshot: look, render: statement,
                                                     codec: profile.codec == .x264 ? .x264 : .x265,
                                                     decoded: evidence.decodedSignal)
        } catch let e as ColorRefusal {
            return fail(.invalidSource("colour plan refused: \(e)"))
        } catch let e as ExportRefusal {
            return fail(e)
        } catch {
            return fail(.invalidSource("colour plan failed"))
        }
        do {
            let job = try ExportJob.plan(source: source, look: look, profile: profile, freeBytes: free,
                                         artifactBytes: artifactBytesUnbounded, exists: adapter.exists, colour: colour)
            // Owner rule 2026-12-19 02:27: the estimate, the free space and the decision go in the export log, so a
            // refusal (or a start that later stops at the reserve) can be explained without another run.
            // The encoder this profile names must exist in the linked provider before the job starts: a missing one is a
            // plan refusal with its name, not a first-frame failure that leaves a 0 B partial on disk.
            let providerContainer = job.mux.ext == "mkv" ? "matroska" : (job.mux.ext == "mov" ? "mov" : "mp4")
            if let why = ExportEncoderPlanCheck.missingEncoder(profile: job.profile, container: providerContainer) {
                return fail(.encoderUnavailable(why))
            }
            ExportAsSeenAction.diagRow("budget", "preflight estimate=\(job.budget.capBytes) B free=\(free) B reserve=\(ExportBudget.diskFloorBytes) B artifacts=\(artifactBytesUnbounded) B decision=start (the running job stops at the reserve, checked every \(ExportBudget.diskCheckEveryBytes) B written)")
            // The raster the scripts were held to (a7/a8 echo) must be the raster the plan committed to. fit() is pure
            // over the same inputs, so a mismatch means those inputs moved under the capture: refuse, never reconcile.
            guard job.raster.w == expectedRaster.width, job.raster.h == expectedRaster.height else {
                missing.append("same picture size through the capture: plan \(job.raster.w)x\(job.raster.h), scripts held to \(expectedRaster.width)x\(expectedRaster.height) (did the crop change during the capture?)")
                return fail(.mediaChangedDuringCapture)
            }
            return ExportPreflightResult(job: job, refusal: nil, missing: missing, capture: capture)
        } catch {
            return fail((error as? ExportRefusal) ?? .invalidSource("plan failed"))
        }
    }

    /// Runs the preflight off the calling thread and delivers exactly one result on `deliver`. If the work has not finished after
    /// `timeoutSeconds`, a typed refusal is delivered and the late result is dropped. The blocked adapter call itself is NOT cancelled
    /// (a stuck producer keeps its background thread); this only guarantees the UI thread is never held. Producer-side bounds are not proven.
    public static func runAsync(adapter: ExportSnapshotAdapter, profile: ExportProfile = ExportProfile(), timeoutSeconds: Double,
                                work: DispatchQueue = .global(qos: .userInitiated), deliver: DispatchQueue = .main,
                                onColourEvidence: ((ExportColourEvidence) -> Void)? = nil,
                                completion: @escaping (ExportPreflightResult) -> Void) {
        let once = OnceFlag()
        work.async {
            let r = run(adapter: adapter, profile: profile, onColourEvidence: onColourEvidence)
            deliver.async { if once.claim() { completion(r) } }
        }
        deliver.asyncAfter(deadline: .now() + timeoutSeconds) {
            if once.claim() {
                completion(ExportPreflightResult(job: nil, refusal: .incompleteLook("preflight did not finish in \(Int(timeoutSeconds)) s; nothing was started"),
                                                 missing: ["source/look capture did not finish"], capture: nil))
            }
        }
    }

    /// The start fence: the file the playing player opened (identity recorded at its load) must be the very file the job was planned for, by device, inode, size and
    /// integer mtime. The adapter must answer with that identity; when it cannot, the fence refuses. It never substitutes a stat of the planned path:
    /// that would compare the file with itself and could not refuse anything (an adapter that has no open receipt, like the headless driver, supplies the
    /// identity itself and says so at its own definition).
    /// `captureIdentity` is the identity the capture took at Start build from a descriptor this app opened (the
    /// local-file/mpv path, whose backend has no open receipt). It is not a stat of the planned path taken here, and
    /// it is not a claim that the rendered input is bound: it restores the pre-fence comparison, and the plan/now
    /// recheck below plus the in-run feed identity still refuse a file that changed. A backend that has an open
    /// receipt (the native host) always wins: its identity is used and the capture identity is not consulted.
    public static func startFence(job: ExportJob, adapter: ExportSnapshotAdapter,
                                  captureIdentity: ExportFileIdentity? = nil) -> ExportRefusal? {
        let receipt = adapter.playingSourceIdentity()
        guard let playing = receipt ?? captureIdentity else {
            // Name the leg that is missing: after the restoration the fence can fail for two different reasons, and the old
            // single sentence sent a reader to the wrong one.
            return .invalidSource(captureIdentity == nil
                ? "source identity unavailable: neither the playing player's opened file nor the capture's Start-build identity was recorded"
                : "source identity unavailable: the playing player's opened file is not recorded and no capture identity was passed")
        }
        guard let planned = adapter.fileIdentity(job.source.path) else { return .mediaChangedDuringCapture }
        guard playing.device == planned.device, playing.inode == planned.inode, playing.bytes == job.source.bytes, playing.mtimeNs == job.source.mtimeNs,
              planned.bytes == job.source.bytes, planned.mtimeNs == job.source.mtimeNs else { return .mediaChangedDuringCapture }
        return nil
    }

    /// Plan preview is not permission: right before any encode would start, disk and output names are measured again.
    public static func recheckBeforeCommit(job: ExportJob, adapter: ExportSnapshotAdapter) -> ExportRefusal? {
        guard let id = adapter.fileIdentity(job.source.path), id.bytes == job.source.bytes, id.mtimeNs == job.source.mtimeNs else { return .mediaChangedDuringCapture }
        guard let free = adapter.freeBytes(near: job.source.path) else { return .invalidFreeBytes(-1) }
        do { try job.budget.checkDisk(freeBytes: free, artifactBytes: artifactBytesUnbounded) } catch { return (error as? ExportRefusal) ?? .invalidFreeBytes(free) }
        // Owner rule 2026-12-19 02:27: if the volume cannot hold the export, say so before the first frame. The estimate is the
        // last published run's measured ratio (never a fixed multiple, which misses in both directions).
        ExportBudget.noteSourceBytesForEstimate(job.source.bytes)
        do { try job.budget.checkEstimate(freeBytes: free, artifactBytes: artifactBytesUnbounded, measuredRatio: ExportSizeMeasurement.measuredRatio()) }
        catch { return (error as? ExportRefusal) ?? .invalidFreeBytes(free) }
        if adapter.exists(job.output.final) || adapter.exists(job.output.partial) { return .noFreeOutputName }
        return nil
    }
}

private final class OnceFlag {
    private let lock = NSLock(); private var taken = false
    func claim() -> Bool { lock.lock(); defer { lock.unlock() }; if taken { return false }; taken = true; return true }
}

// MARK: - ExportSnapshotAdapter.swift
// Picture/ExportSnapshotAdapter.swift
// The read-only inputs an export preflight needs from the running app, behind one protocol.
// Uses: GorAVCore (SourceOpenReceipt)
// Engine: none

/// What the player reports about the current media. Raw values: nothing here is validated.
public struct ExportMediaFacts: Equatable {
    public var path: String
    public var durationSeconds: Double
    public var displayWidth: Double
    public var displayHeight: Double
    public init(path: String, durationSeconds: Double, displayWidth: Double, displayHeight: Double) {
        self.path = path; self.durationSeconds = durationSeconds; self.displayWidth = displayWidth; self.displayHeight = displayHeight
    }
}

/// Identity of the open source file: device, inode, size, mtime and the fully resolved path (symlinks followed).
/// The adapter must read it from one open descriptor (fstat), so a replaced or re-linked file differs.
public struct ExportFileIdentity: Equatable {
    public var device: UInt64, inode: UInt64, bytes: Int64, mtimeNs: Int64, resolvedPath: String
    public init(device: UInt64, inode: UInt64, bytes: Int64, mtimeNs: Int64, resolvedPath: String) {
        self.device = device; self.inode = inode; self.bytes = bytes; self.mtimeNs = mtimeNs; self.resolvedPath = resolvedPath
    }
}

extension ExportFileIdentity {
    /// The identity of the open object a native decoder session reads through, field for field (no re-stat, no path lookup).
    public init(openReceipt r: SourceOpenReceipt) {
        self.init(device: r.identity.device, inode: r.identity.inode, bytes: r.identity.bytes, mtimeNs: r.identity.mtimeNs, resolvedPath: r.resolvedPath)
    }
}

/// The accepted host load identity a producer receipt was bound to (PollEngine's epoch-tagged accept-time query).
/// Carried, never global: a preflight result binds it to the one capture job it was read for.
public struct ExportAcceptedIdentity: Equatable {
    public var session: String, opening: UInt64, path: String
    public init(session: String, opening: UInt64, path: String) { self.session = session; self.opening = opening; self.path = path }
}

/// The typed /6 capture a successful lookSnapshot returns: the validated look plus the raster tuple and the load
/// receipt the scripts were held to, the producer-run verification flag, and the accepted identity the receipt was
/// bound to through the host request epoch (a reply-epoch binding: it does not prove the producer load had settled
/// at query time). acceptedIdentity nil = no epoch-bound identity was available: producerRunVerified is then false
/// and admission must treat the receipt as explicit-unknown (first parse/schema shape only, never freshness proof).
public struct ExportLookCapture: Equatable {
    public var mediaPath: String
    public var look: PhotonLookSnapshot
    public var raster: PhotonLookRaster
    public var loadReceipt: PhotonLoadReceipt
    public var producerRunVerified: Bool
    public var acceptedIdentity: ExportAcceptedIdentity?
    /// The dev/inode/bytes/mtime of the file the capture was taken against, recorded at capture time from the same
    /// open descriptor family as `fileIdentity`. nil = not recorded: the capture fence refuses (explicit-unknown),
    /// because a file replaced between the capture and the plan would otherwise pass every path/bytes check made later.
    public var sourceIdentity: ExportFileIdentity?
    /// The capture-start export epoch from the snapshot envelope; nil = no export epoch was active at capture time.
    /// Part of the producer run context: a reset advances the epoch strictly, so any advance makes this capture's
    /// run context stale by plain inequality. Separate from loadGen: within-run load_gen moves are not staleness.
    public var exportEpoch: Int64?
    public init(mediaPath: String, look: PhotonLookSnapshot, raster: PhotonLookRaster, loadReceipt: PhotonLoadReceipt,
                producerRunVerified: Bool, acceptedIdentity: ExportAcceptedIdentity?, sourceIdentity: ExportFileIdentity?,
                exportEpoch: Int64? = nil) {
        self.mediaPath = mediaPath; self.look = look; self.raster = raster; self.loadReceipt = loadReceipt
        self.producerRunVerified = producerRunVerified; self.acceptedIdentity = acceptedIdentity
        self.sourceIdentity = sourceIdentity; self.exportEpoch = exportEpoch
    }
}

/// Read-only by construction: no member writes, creates or starts anything.
/// Every optional answer means "not available": the preflight turns that into a typed refusal, never a default.
public protocol ExportSnapshotAdapter {
    func mediaFacts() -> ExportMediaFacts?
    func isLocalFile(_ path: String) -> Bool
    func fileIdentity(_ path: String) -> ExportFileIdentity?
    /// The identity (device, inode, size, mtimeNs) of the file the PLAYING player actually opened, recorded at its load. nil = the player does not know it:
    /// the start fence refuses. A path name or a current stat(path) is not this identity.
    func playingSourceIdentity() -> ExportFileIdentity?
    /// Packet payload bytes per stream of the same file. nil = no measured inventory (typed unknown: the preflight
    /// lists it missing). A typed measurement failure is THROWN (InventoryRefusal) and the preflight maps it to its
    /// own explicit refusal - the distinction (source changed / probe unavailable / deadline / cancelled) is never
    /// flattened into the nil answer.
    func streamInventory(for path: String) throws -> [ExportSourceStream]?
    /// The Photon look captured for the same media. Throws a refusal when it cannot be captured.
    /// Must give up and throw (incompleteLook) when `deadlineSeconds` pass; the preflight never waits without a bound.
    /// `expectedEncodeRaster` is the preflight/plan fit() result (ExportFitBox.fit on the same display dims the plan
    /// will use - never the raw display/window dims), sent to the scripts as request args a7/a8 and held to its echo.
    func lookSnapshot(for path: String, deadlineSeconds: Double, expectedEncodeRaster: PhotonEncodeRaster?) throws -> ExportLookCapture
    /// Changes whenever the player loads, reloads or replaces media; the same value before and after a capture means the same playback. nil = the player has no such counter (refused, never guessed).
    func playerGeneration() -> Int?
    func freeBytes(near path: String) -> Int64?
    func exists(_ path: String) -> Bool
    /// Probe evidence for the colour plan, captured under the same load-generation fence as
    /// the look snapshot. nil = the app cannot supply it: the preflight lists it missing and makes no
    /// plan (typed unknown, never a default).
    func colourEvidence(for path: String) -> ExportColourEvidence?
}

// MARK: - ExportMenu.swift
// UI/ExportMenu.swift
// The one-page "encode" menu model (owner layout 2026-11-26 22:15): export; separator; dimmed "settings" heading; x264, x265; separator; resolutions; separator; gor, crf 12..22. Lowercase labels, no archive wording.
// Uses: Foundation, Platform/ExportProfile, Picture/ExportSettings
// Engine: none

/// One row in the model. The AppKit binding maps rows to NSMenuItems; the
/// model carries the tags so rebuild hygiene (tag-or-clear) is decided here.
public struct ExportMenuRow: Equatable {
    public enum RowKind: Equatable {
        /// The "export" action row (tag 7403), first row of the encode page.
        case action
        /// The "encode" menu parent item (tag 7414).
        case settingsSubmenu
        /// The dimmed, non-selectable live status row under the action row while an export runs (tag 7417).
        case status
        /// The dimmed, non-selectable "settings" section heading (tag 7415).
        case heading
        /// A selectable option inside the submenu.
        case option
        /// A group separator. Separators are tagged so a rebuild can find and
        /// clear them; untagged separators accumulate across rebuilds.
        case separator
    }

    public let kind: RowKind
    public let title: String
    public let tag: Int
    public let isChecked: Bool
    public let isEnabled: Bool
    /// Why the row is disabled, for the binding to surface (tooltip/subtitle).
    /// Nil when enabled.
    public let disabledReason: String?
    /// The option value this row selects, when kind == .option.
    public let representedValue: String?

    public static func separator(tag: Int) -> ExportMenuRow {
        ExportMenuRow(kind: .separator, title: "", tag: tag,
                      isChecked: false, isEnabled: false,
                      disabledReason: nil, representedValue: nil)
    }
}

/// Whether a coordinator/render/encode route exists for Export As Seen.
/// Invariant: the action may enable only when a route is present.
public enum ExportEncodeRoute: Equatable {
    case unavailable(reason: String)
    // An accepted route adds: case available(routeID: String)
}

/// Tags reserved by this model. Rebuild hygiene depends on every dynamic row
/// and separator carrying one of these tags.
public enum ExportMenuTags {
    public static let action = 7403              // "Export As Seen" action item
    public static let separatorCodec = 7411      // between the export row and the settings heading
    public static let settingsHeading = 7415     // dimmed "settings" section heading
    public static let separatorResolution = 7412 // before the resolution group
    public static let separatorQuality = 7413    // before the quality group
    public static let settingsSubmenu = 7414     // the "encode" menu row
    public static let runStatus = 7417           // dimmed live status row under the action row while an export runs
    public static let separatorFramePath = 7418  // before the frame-path group (png / libmpv, EXPORT-PLAN step 2 A/B test)
}

/// The live run state the menu mirrors (arch-199ek item 2c): while non-nil the action row reads "stop export"
/// and one dimmed status row sits under it; nil restores the 2026-11-26 22:15 layout exactly.
public struct ExportRunState: Equatable {
    /// The dimmed status line (the same text the sticky HUD shows).
    public var status: String
    public init(status: String) { self.status = status }
}

/// Builds the action row plus the Export Settings submenu rows from a profile
/// and the current source state. Pure model: no AppKit, no menu wiring.
public struct ExportMenu {

    /// The user's stored selection. Checkmarks follow this profile exactly,
    /// even when the selection is currently unusable (x264 under HDR):
    /// the UI never silently substitutes another codec.
    public let profile: ExportProfile

    /// Tri-state HDR knowledge of the current source. nil = UNKNOWN.
    /// UNKNOWN is never defaulted to SDR.
    public let sourceHDR: Bool?

    /// The encode route state. Without an accepted route the action is
    /// always disabled and says why.
    public let encodeRoute: ExportEncodeRoute

    /// Non-nil while an export runs: the action row becomes the stop row and a dimmed status row appears under it.
    public let runState: ExportRunState?

    /// The chosen frame path ("png" or "libmpv", ExportSettings.framePaths); the last group of the encode page (owner design 2026-11-30 04:08).
    public let framePath: String

    public init(profile: ExportProfile, sourceHDR: Bool?, encodeRoute: ExportEncodeRoute, runState: ExportRunState? = nil, framePath: String = "png") {
        self.profile = profile
        self.sourceHDR = sourceHDR
        self.encodeRoute = encodeRoute
        self.runState = runState
        self.framePath = framePath
    }

    // MARK: - Owner-designated option sets and labels

    /// Quality rows in menu order: the "gor" quality first, then the CRF
    /// presets in the contract's allowed set order.
    /// Codec rows in the owner's order: x264 first, then x265.
    public static let codecRows: [ExportCodec] = [.x264, .x265]

    public static let menuTitle = "encode"
    public static let exportTitle = "export"
    public static let stopExportTitle = "stop export"
    public static let settingsHeadingTitle = "settings"

    public static let qualityRows: [ExportQuality] =
        [.gor] + ExportQuality.allowedCRF.map { .crf($0) }

    public static func codecTitle(_ codec: ExportCodec) -> String {
        codec.rawValue // "x265" / "x264"
    }

    /// Labels come from the persistence/API owner's helpers so the menu and
    /// the store never drift: "Source", "CRF 12 Archive", "gor", "CRF N".
    public static func resolutionTitle(_ resolution: ExportResolution) -> String {
        ExportSettings.resolutionTitle(resolution).lowercased()   // "source", "480p" ...
    }

    /// "gor", "crf 12" ... "crf 22": lowercase, no archive wording.
    public static func qualityTitle(_ quality: ExportQuality) -> String {
        switch quality {
        case .gor: return "gor"
        case .crf(let c): return "crf \(c)"
        }
    }

    // MARK: - HDR / codec compatibility

    /// Refusal shown when an HDR source meets the 8-bit codec.
    public static let x264HDRDisabledReason = "x264 is 8-bit and is disabled for HDR sources"

    private static func codecCanCarryHDR(_ codec: ExportCodec) -> Bool {
        codec == .x265
    }

    // MARK: - Action availability

    /// The gate that applies once an encode route exists.
    /// Order: HDR knowledge, then codec/HDR compatibility.
    /// A nil sourceHDR (UNKNOWN) blocks the action; it is never treated as SDR.
    public static func postRouteDisabledReason(sourceHDR: Bool?, profile: ExportProfile) -> String? {
        guard let hdr = sourceHDR else {
            return "Source HDR state is unknown"
        }
        if hdr && !codecCanCarryHDR(profile.codec) {
            return x264HDRDisabledReason
        }
        return nil
    }

    /// The reason the Export As Seen action is disabled, or nil when it can run.
    /// The route check comes first: without an accepted route the action is
    /// always unavailable and says so. The action reports its state; it never
    /// fakes progress or success.
    public var actionDisabledReason: String? {
        switch encodeRoute {
        case .unavailable(let reason):
            return "export is not available: \(reason)"
        }
        // When an `.available` route case lands, the gate becomes:
        // return Self.postRouteDisabledReason(sourceHDR: sourceHDR, profile: profile)
    }

    /// The "Export As Seen" action row. While an export runs it is the stop row (arch-199ek item 2c).
    public var actionRow: ExportMenuRow {
        let reason = actionDisabledReason
        return ExportMenuRow(
            kind: .action,
            title: runState == nil ? Self.exportTitle : Self.stopExportTitle,
            tag: ExportMenuTags.action,
            isChecked: false,
            isEnabled: reason == nil,
            disabledReason: reason,
            representedValue: nil
        )
    }

    // MARK: - Settings submenu

    /// Whether a codec row accepts a new selection. Unavailable combinations
    /// (x264 under known-HDR) stay visible and stay checked if already
    /// selected, but refuse new selection with a reason. HDR-UNKNOWN blocks
    /// nothing in the settings menu; it only blocks the action.
    private func codecDisabledReason(_ codec: ExportCodec) -> String? {
        if sourceHDR == true && !Self.codecCanCarryHDR(codec) {
            return Self.x264HDRDisabledReason
        }
        return nil
    }

    /// The one-page encode menu rows. The first row is the "encode" parent (consumers drop it); the rest is the page:
    /// export, separator, dimmed "settings" heading, codecs, separator, resolutions, separator, qualities.
    public var settingsRows: [ExportMenuRow] {
        let export = actionRow
        var rows: [ExportMenuRow] = [
            ExportMenuRow(kind: .settingsSubmenu, title: Self.menuTitle, tag: ExportMenuTags.settingsSubmenu,
                          isChecked: false, isEnabled: true,
                          disabledReason: nil, representedValue: nil),
            export,
        ]
        if let run = runState {
            rows.append(ExportMenuRow(kind: .status, title: run.status, tag: ExportMenuTags.runStatus,
                                      isChecked: false, isEnabled: false,
                                      disabledReason: nil, representedValue: nil))
        }
        rows += [
            .separator(tag: ExportMenuTags.separatorCodec),
            ExportMenuRow(kind: .heading, title: Self.settingsHeadingTitle, tag: ExportMenuTags.settingsHeading,
                          isChecked: false, isEnabled: false,
                          disabledReason: nil, representedValue: nil),
        ]
        for codec in Self.codecRows {
            let reason = codecDisabledReason(codec)
            rows.append(ExportMenuRow(
                kind: .option,
                title: Self.codecTitle(codec),
                tag: 0,
                isChecked: profile.codec == codec,
                isEnabled: reason == nil,
                disabledReason: reason,
                representedValue: "codec.\(codec.rawValue)"
            ))
        }
        rows.append(.separator(tag: ExportMenuTags.separatorResolution))
        for resolution in ExportResolution.allCases {
            rows.append(ExportMenuRow(
                kind: .option,
                title: Self.resolutionTitle(resolution),
                tag: 0,
                isChecked: profile.resolution == resolution,
                isEnabled: true,
                disabledReason: nil,
                representedValue: "resolution.\(resolution.rawValue)"
            ))
        }
        rows.append(.separator(tag: ExportMenuTags.separatorQuality))
        for quality in Self.qualityRows {
            rows.append(ExportMenuRow(
                kind: .option,
                title: Self.qualityTitle(quality),
                tag: 0,
                isChecked: profile.quality == quality,
                isEnabled: true,
                disabledReason: nil,
                representedValue: "quality.\(ExportSettings.text(quality))"
            ))
        }
        // Encoder search effort (owner 2026-12-19 03:42). Same handler and same row shape as the quality rows above: the
        // row writes ExportSettings.speedKey and ExportEncoderArgs.build is the only consumer. Archive is the default and
        // the preset every export used before this row existed, so an untouched install behaves exactly as before.
        for speed in ExportSpeed.allCases {
            rows.append(ExportMenuRow(
                kind: .option,
                title: speed.rawValue,
                tag: 0,
                isChecked: profile.speed == speed,
                isEnabled: true,
                disabledReason: nil,
                representedValue: "speed.\(speed.rawValue)"
            ))
        }
        // Frame path A/B (EXPORT-PLAN step 2): "png" = window screenshots (ExportMpvProcessSource, unchanged), "libmpv" = render API (ExportLibmpvRenderSource). No fallback between them.
        rows.append(.separator(tag: ExportMenuTags.separatorFramePath))
        for path in ExportSettings.framePaths {
            rows.append(ExportMenuRow(
                kind: .option,
                title: path,
                tag: 0,
                isChecked: framePath == path,
                isEnabled: true,
                disabledReason: nil,
                representedValue: "framepath.\(path)"
            ))
        }
        return rows
    }
}

// MARK: - Idempotent install (surface sync)

extension ExportMenu {

    /// One item on a menu surface, reduced to what a sync decision needs.
    /// The AppKit binding maps NSMenuItems to and from this shape; the sync
    /// itself stays pure and testable.
    public struct SurfaceItem: Equatable {
        public var tag: Int
        public var title: String
        public var isSeparator: Bool
        public var isChecked: Bool
        public var isEnabled: Bool
        public var disabledReason: String?
        public var representedValue: String?
        /// Non-nil when the item carries a submenu (the settings row).
        public var submenu: [SurfaceItem]?

        public init(tag: Int, title: String, isSeparator: Bool = false, isChecked: Bool = false,
                    isEnabled: Bool = true, disabledReason: String? = nil,
                    representedValue: String? = nil, submenu: [SurfaceItem]? = nil) {
            self.tag = tag; self.title = title; self.isSeparator = isSeparator
            self.isChecked = isChecked; self.isEnabled = isEnabled
            self.disabledReason = disabledReason; self.representedValue = representedValue
            self.submenu = submenu
        }
    }

    /// Tags this model owns on the top-level surface. Any other tag is an
    /// unrelated item and is never touched.
    public static let ownedSurfaceTags: [Int] =
        [ExportMenuTags.action, ExportMenuTags.settingsSubmenu]

    /// Tags that only an earlier layout put on the top-level surface (the standalone action row). They are removed on sync; the action now lives inside the encode page.
    public static let legacySurfaceTags: [Int] = [ExportMenuTags.action]

    /// Syncs a menu surface with this model. Invariants:
    /// - After sync, the surface carries exactly one encode item (tag 7414) and no standalone action row (tag 7403; the export action is the first row inside the encode page). Duplicate owned items from
    ///   an earlier untagged or repeated install are removed, first kept.
    /// - Owned items found on the surface are updated in place at their
    ///   current position; missing owned items are appended (action, then
    ///   settings). Unrelated items are preserved untouched and in order.
    /// - The settings submenu's contents are fully owned and replaced as a
    ///   block on every sync: separators keep their tags, option checkmarks
    ///   follow the model's current profile. Re-running sync with fresh
    ///   settings is how state sync reaches an installed menu.
    /// - Idempotent: sync(sync(surface)) == sync(surface).
    public static func sync(surface: [SurfaceItem], with model: ExportMenu) -> [SurfaceItem] {
        let settingsItem = SurfaceItem(
            tag: ExportMenuTags.settingsSubmenu,
            title: menuTitle,
            submenu: model.settingsRows.dropFirst().map { row in
                SurfaceItem(
                    tag: row.tag,
                    title: row.title,
                    isSeparator: row.kind == .separator,
                    isChecked: row.isChecked,
                    isEnabled: row.isEnabled,
                    disabledReason: row.disabledReason,
                    representedValue: row.representedValue
                )
            }
        )

        var result: [SurfaceItem] = []
        var seen = false
        for item in surface {
            if legacySurfaceTags.contains(item.tag) { continue }   // old standalone action row: dropped
            if item.tag == ExportMenuTags.settingsSubmenu {
                guard !seen else { continue }                      // duplicate encode item: drop
                seen = true
                result.append(settingsItem)                        // update in place at the existing position
            } else {
                result.append(item)                                // unrelated: preserved untouched
            }
        }
        if !seen { result.append(settingsItem) }
        return result
    }
}

// MARK: - ExportStartAssembly.swift
// App/ExportStartAssembly.swift: merged with ExportFrameChannelWiring.swift (pure move)


// MARK: - ExportStartAssembly
// App/ExportStartAssembly.swift
// W-gdb-199eb-20 (PANELS): the real Start build for Export As Seen. Assembles ExportStartInputs from the preflight's
// products (plan, capture, the recorded colour evidence) plus Photon's readback pixel source and ENCODE's backend /
// copy-proof parts. The build runs on main, where no probe/IO is allowed (the provider rule): the colour evidence
// the contract needs was recorded by ExportStartRecordingAdapter while the preflight ran off-main (present()
// installs it). A missing leg fails the build closed (nil -> the panel's typed .noProvider), never a default.
// Uses: ExportStartInputs, ExportStartContract, ExportRunComposition, ExportRunConstruction, ExportCopyProof,
//       ExportReadbackPixelSource, ExportRendererReadbackAdapter, PosixExportFileSystem, ExportAdmission

/// arch-199ek 2b: one run's live progress, fed from two directions and consumed by one sink. Frames written are
/// counted by ExportCountingFrameFeed; planned is the feed's declared expectedFrameCount (the pipeline's own
/// contract, not a second plan read). Bytes written come from the runner's sink via ExportStartInputs.onBytesWritten.
/// The sink runs at most once per second (throttled in ExportAsSeenAction.updateEncodeProgress) and only reads.
struct ExportRunProgressSnapshot {
    let framesWritten: Int64
    let plannedFrames: Int64      // the feed's declared count; <= 0 = unknown: no percent/ETA is shown
    let bytesWritten: Int64
    let elapsedSeconds: Double
}

final class ExportRunProgressBox {
    private let lock = NSLock()
    private var framesWritten: Int64 = 0
    private var plannedFrames: Int64 = -1
    private var bytesWritten: Int64 = 0
    private var startUptime: TimeInterval?
    private var lastFrameUptime: TimeInterval?
    private var videoSeconds: Double?
    private let createdUptime = ProcessInfo.processInfo.systemUptime
    private let sink: ((ExportRunProgressSnapshot) -> Void)?
    init(sink: ((ExportRunProgressSnapshot) -> Void)?) { self.sink = sink }
    func setPlanned(_ n: Int64) { lock.lock(); plannedFrames = n; lock.unlock() }
    /// The planned video length in seconds (the plan's own end: last pts + last duration), for the speed row. nil = unknown (the row says so).
    func setVideoSeconds(_ s: Double?) { lock.lock(); videoSeconds = s; lock.unlock() }
    /// One line for gor_diag at the end of the render phase (199em item 4 prep): wall seconds, wall seconds per minute of video, ratio to real time (wall / video; 1.0 = real time), frames per
    /// second, and the time from the run's build to its first frame (mpv start, scripts, probe). Fixed size. A count of 0 frames or an unknown length says so instead of dividing.
    func speedRow(ended: String) -> String {
        lock.lock(); defer { lock.unlock() }
        let now = ProcessInfo.processInfo.systemUptime
        let open = startUptime.map { $0 - createdUptime }
        let wall = startUptime.map { (lastFrameUptime ?? $0) - $0 }
        func f(_ v: Double?) -> String { v.map { String(format: "%.2f", $0) } ?? "n/a" }
        var perMin: Double?, ratio: Double?, fps: Double?
        if let w = wall, let v = videoSeconds, v > 0, framesWritten > 1 { perMin = w / v * 60; ratio = w / v }
        if let w = wall, w > 0, framesWritten > 1 { fps = Double(framesWritten - 1) / w }
        return "\(ended) frames=\(framesWritten)/\(plannedFrames) openToFirstFrame=\(f(open))s frameWall=\(f(wall))s total=\(f(now - createdUptime))s video=\(f(videoSeconds))s wallPerVideoMinute=\(f(perMin))s ratioToRealTime=\(f(ratio))x fps=\(f(fps))"
    }
    func noteFrame() {
        lock.lock()
        if startUptime == nil { startUptime = ProcessInfo.processInfo.systemUptime }
        framesWritten += 1
        lastFrameUptime = ProcessInfo.processInfo.systemUptime
        let s = snapshotLocked()
        lock.unlock()
        sink?(s)
    }
    func noteBytes(_ n: Int64) {
        lock.lock()
        bytesWritten = n
        let s = snapshotLocked()
        lock.unlock()
        sink?(s)
    }
    private func snapshotLocked() -> ExportRunProgressSnapshot {
        ExportRunProgressSnapshot(framesWritten: framesWritten, plannedFrames: plannedFrames, bytesWritten: bytesWritten,
                                  elapsedSeconds: startUptime.map { ProcessInfo.processInfo.systemUptime - $0 } ?? 0)
    }
}

/// arch-199ek 2b: the makeFeed wrapper. Counts the frames the producer feed delivers to the pipeline (= frames
/// handed to the encoder); planned is the wrapped feed's declared expectedFrameCount, read once at construction.
/// Everything else forwards verbatim; on a construction refusal the composition still releases exactly one feed
/// (this wrapper) and release() forwards, so the ownership contract is unchanged.
final class ExportCountingFrameFeed: ExportRGBA64FrameFeed {
    private let inner: ExportRGBA64FrameFeed
    private let box: ExportRunProgressBox
    init(wrapping inner: ExportRGBA64FrameFeed, box: ExportRunProgressBox) {
        self.inner = inner; self.box = box
        box.setPlanned(inner.expectedFrameCount)
    }
    var timeBase: ExportTimeBase { inner.timeBase }
    var sourceIdentity: ExportSourceIdentity { inner.sourceIdentity }
    var expectedFrameCount: Int64 { inner.expectedFrameCount }
    var runContext: ExportProducerRunContext? { inner.runContext }
    var releasePending: Bool { inner.releasePending }
    func release() { inner.release() }
    func interrupt() { inner.interrupt() }
    func frames(job: ExportJob, deliver: (ExportRGBA64Frame) throws -> Void) throws {
        var ended = "completed"
        defer { ExportAsSeenAction.diagRow("render-speed", box.speedRow(ended: ended)) }
        do { try inner.frames(job: job) { frame in
            box.noteFrame()
            try deliver(frame)
        } } catch { ended = "stopped(\(type(of: error)))"; throw error }
    }
}

/// One run's resolved wire plan (W-gdb-199eb-22): the SOURCE file's own pts-only plan (gor_export_video_pts, stat-pinned
/// dev/ino/size/mtime) and the ExportWireTimeline derived from it in the same read, anchored on the plan's first pts (mp4/mkv
/// start_time is the first pts; the player rebases to start, so the reset line and every frame request agree with the
/// presented-frame pts the readback handle records). Written exactly once per build, at backend creation (background queue —
/// I/O is legal there); the reset line (owner queue), the plan leg and the frame channel's wire timing all read this one box.
/// A failed read is stored as the typed reason: the reset legs answer nil (the reset emit refuses typed) and the plan leg
/// rethrows — never a (0,0) default, never an invented plan.
/// The last text the render feed builder refused with (199eo item 5): the terminal refusal carries these words, the same ones the render-plan row carries.
final class ExportRefusalTextBox {
    private let lock = NSLock()
    private var text: String?
    func set(_ t: String?) { lock.lock(); text = t; lock.unlock() }
    func get() -> String? { lock.lock(); defer { lock.unlock() }; return text }
}
final class ExportRunPlanBox {
    enum State { case unresolved, failed(String), resolved(ExportSourcePtsPlan, ExportWireTimeline) }
    private let lock = NSLock()
    private var state: State = .unresolved
    func storeFailure(_ why: String) { lock.lock(); state = .failed(why); lock.unlock() }
    func store(_ plan: ExportSourcePtsPlan, _ timeline: ExportWireTimeline) { lock.lock(); state = .resolved(plan, timeline); lock.unlock() }
    func with<R>(_ body: (State) throws -> R) rethrows -> R { lock.lock(); defer { lock.unlock() }; return try body(state) }
    /// The resolved wire timeline only (the frame channel's wire-timing leg). nil = unresolved or failed.
    var timeline: ExportWireTimeline? { with { guard case .resolved(_, let tl) = $0 else { return nil }; return tl } }
}
/// The typed plan-leg failure: the run's source pts plan was never successfully read (or the read failed typed).
enum ExportRunPlanError: Error, Equatable { case unreadable(String) }

/// One preflight session's colour probe + measured stream inventory, recorded off-main by ExportStartRecordingAdapter
/// and read once by the Start build on main. Single slot (the latest panel session), path-matched: a miss or a path
/// mismatch fails the build closed. Never a probe, never a default.
final class ExportStartEvidenceStash {
    static let shared = ExportStartEvidenceStash()
    private let lock = NSLock()
    private var evidencePath: String?
    private var evidence: ExportColourEvidence?
    private var streamsPath: String?
    private var streams: [ExportSourceStream]?
    private var playingPath: String?
    private var playing: ExportMpvPlayingState?

    func recordEvidence(_ e: ExportColourEvidence, path: String) {
        lock.lock(); evidencePath = path; evidence = e; lock.unlock()
    }
    func recordStreams(_ s: [ExportSourceStream], path: String) {
        lock.lock(); streamsPath = path; streams = s; lock.unlock()
    }
    /// The playing mpv's own render state (scripts, script-opts, vf, cscale) read next to the look capture (199em item 2). nil = not read or it moved during the capture: the render route refuses.
    func recordPlaying(_ s: ExportMpvPlayingState?, path: String) { lock.lock(); playingPath = path; playing = s; lock.unlock() }
    func playingState(for path: String) -> ExportMpvPlayingState? { lock.lock(); defer { lock.unlock() }; return playingPath == path ? playing : nil }
    func final(for path: String) -> (evidence: ExportColourEvidence, streams: [ExportSourceStream])? {
        lock.lock(); defer { lock.unlock() }
        guard evidencePath == path, streamsPath == path, let evidence, let streams else { return nil }
        return (evidence, streams)
    }
}

/// Wraps the panel session's snapshot adapter: every member forwards verbatim; the colour probe and the measured
/// stream inventory are additionally recorded into the stash for the Start build (main thread, no probe/IO there).
/// nil answers record nothing — a typed unknown stays a typed unknown.
struct ExportStartRecordingAdapter: ExportSnapshotAdapter {
    let base: ExportSnapshotAdapter
    let stash: ExportStartEvidenceStash
    init(base: ExportSnapshotAdapter, stash: ExportStartEvidenceStash = .shared) { self.base = base; self.stash = stash }
    func mediaFacts() -> ExportMediaFacts? { base.mediaFacts() }
    func isLocalFile(_ path: String) -> Bool { base.isLocalFile(path) }
    func fileIdentity(_ path: String) -> ExportFileIdentity? { base.fileIdentity(path) }
    func playingSourceIdentity() -> ExportFileIdentity? { base.playingSourceIdentity() }
    func streamInventory(for path: String) throws -> [ExportSourceStream]? {
        let s = try base.streamInventory(for: path)
        if let s { stash.recordStreams(s, path: path) }
        return s
    }
    func lookSnapshot(for path: String, deadlineSeconds: Double, expectedEncodeRaster: PhotonEncodeRaster?) throws -> ExportLookCapture {
        try base.lookSnapshot(for: path, deadlineSeconds: deadlineSeconds, expectedEncodeRaster: expectedEncodeRaster)
    }
    func playerGeneration() -> Int? { base.playerGeneration() }
    func freeBytes(near path: String) -> Int64? { base.freeBytes(near: path) }
    func exists(_ path: String) -> Bool { base.exists(path) }
    func colourEvidence(for path: String) -> ExportColourEvidence? {
        let e = base.colourEvidence(for: path)
        if let e { stash.recordEvidence(e, path: path) }
        return e
    }
}

/// The backend the operation's makeBackend creates and the copy-proof that must verify that SAME instance (ENCODE's
/// wiring rule, 2026-11-27: a different object proves nothing; a non-conforming backend passes nil, which the runner
/// turns into a typed refusal). The box is per build, so per run.
final class ExportStartBackendBox { var backend: ExportRGBA64Backend? }

/// Holds the one reason a callback reported, readable after the call returns (any thread).
final class ExportLogReason {
    private let lock = NSLock(); private var value = "no reason reported"
    func set(_ v: String) { lock.lock(); value = v; lock.unlock() }
    var text: String { lock.lock(); defer { lock.unlock() }; return value }
}

enum ExportStartAssembly {
    /// The export wire clock: 1/1_000_000 (whole microseconds). Caller's choice per the Photon ruling: every plan
    /// pts must be exact whole µs or the producer refuses typed (timingNotRepresentable), and 1/1e6 keeps every
    /// whole-µs plan representable. One named constant so the owner can change it in one place.
    static let feedTimeBase = ExportTimeBase(num: 1, den: 1_000_000)

    /// ENCODE's copy-proof over the SAME backend the pipeline verifies (ExportCopyProof.make; nil proof = the run
    /// refuses typed after the encode when copies were planned — ExportJobRunner).
    static func copyProof(for box: ExportStartBackendBox) -> (ExportPartialFile) -> String? {
        { partial in
            guard let evidence = box.backend as? ExportCopyTimelineEvidence else {
                return "the encode backend produced no copy timeline evidence for this run"
            }
            return ExportCopyProof.make(evidence: evidence).proof(partial)
        }
    }
    static func copyProofInterrupt(for box: ExportStartBackendBox) -> () -> Void {
        {
            guard let evidence = box.backend as? ExportCopyTimelineEvidence else { return }
            ExportCopyProof.make(evidence: evidence).interrupt()
        }
    }

    /// The Start build. nil legs: no plan/capture (no preflight plan on screen), no mpv render instance (no binary
    /// or config dir), no recorded evidence for this capture's path, no planned encode raster, or the contract's own
    /// qualify refused — every one fails closed, Start stays a typed refusal.
    static func makeInputs(result inResult: ExportPreflightResult, adapter: ExportSnapshotAdapter, mpv: ExportMpvLocation?,
                           stash: ExportStartEvidenceStash = .shared,
                           progress: ((ExportRunProgressSnapshot) -> Void)? = nil) -> ExportStartInputs? {
        func refused(_ why: String) { ExportAsSeenAction.diagRow("start-inputs", "refused: " + why) }
        // The look capture records NO file identity (PhotonLookCapture below: sourceIdentity is an explicit nil, "PLAYBACK owes an opened-file identity at capture"). Both the pts-plan pin and the
        // capture fence (verifyStored) need one, so a Start built on that capture could never read its plan or pass the fence. The identity used here is the decoder's own open receipt
        // (adapter.playingSourceIdentity, fstat of the open descriptor, taken now at Start build), recorded onto the capture the run carries. It is NOT a capture-time identity: it proves the file the
        // player has open now; the fence then requires its bytes and mtime to equal the planned job's, and construction requires dev/ino to equal the stat of the path and the playing identity.
        var result = inResult
        if let mediaPath = result.capture?.mediaPath, result.capture?.sourceIdentity == nil, let playing = adapter.playingSourceIdentity() ?? adapter.fileIdentity(mediaPath) { result.capture?.sourceIdentity = playing }
        guard let job = result.job, let capture = result.capture else {
            refused("plan=\(result.job != nil) capture=\(result.capture != nil)"); return nil
        }
        guard capture.sourceIdentity != nil else { refused("no source file identity: the capture recorded none and the player has no open receipt and the file cannot be opened to stat"); return nil }
        guard let mpv else { refused("no mpv binary or config dir for the render instance"); return nil }
        guard capture.raster.expectedEncode != nil else { refused("the capture carries no planned encode raster"); return nil }
        guard let recorded = stash.final(for: capture.mediaPath) else { refused("no recorded colour evidence for \(capture.mediaPath)"); return nil }
        // The preflight's own final-evidence rule (ExportAsSeenPreflight: the one measured video transfer tag; none
        // or split = nil, and the contract then refuses typed). Nothing else touches the decoded signal, so the
        // contract sees exactly what the transfer gate judged.
        let tags = Set(recorded.streams.filter { $0.kind == .video }.compactMap { $0.colorTransferTag })
        var evidence = recorded.evidence
        evidence.decodedSignal?.sourceTag = tags.count == 1 ? tags.first : nil
        // The render instance's source verdict: the same transfer rule the preflight applied (ExportColourEvidence.transferVerdict). HDR or anything but limited bt709 SDR is refused here too;
        // the render producer then states framesBakedAsSeen only for an SDR verdict.
        guard case .kind(let verdictKind) = ExportColourEvidence.transferVerdict(sourceTag: evidence.decodedSignal?.sourceTag, mpvTRC: evidence.decodedSignal?.transfer) else {
            refused("source transfer verdict is not SDR (sourceTag=\(evidence.decodedSignal?.sourceTag ?? "<none>") mpvTRC=\(evidence.decodedSignal?.transfer ?? "<none>"))"); return nil
        }
        // The run's source pts plan, resolved once at backend creation (background queue) and read back by the render feed. A failed read is a typed refusal, never an invented plan.
        let planBox = ExportRunPlanBox()
        let renderReason = ExportRefusalTextBox()
        let backendBox = ExportStartBackendBox()
        // The plan read pins the job's file identity: the capture's stat snapshot (the same fields the Start fence
        // compares — ExportRunConstruction.startFence). A moved or replaced source fails the pin typed.
        let sourceIdentity: ExportSourceIdentity? = capture.sourceIdentity.map {
            ExportSourceIdentity(dev: $0.device, ino: $0.inode, size: $0.bytes, mtimeNs: $0.mtimeNs)
        }
        // arch-199ek 2b: the per-run progress box. The feed wrapper counts delivered frames (planned = the
        // feed's declared count); the runner's sink reports bytes. nil progress = the inputs are unchanged.
        let progressBox = ExportRunProgressBox(sink: progress)
        return ExportStartInputs(result: result, adapter: adapter, capture: capture, contract: nil,
                                 inner: nil, timeBase: feedTimeBase,
                                 makeBackend: {
                                     #if canImport(gorencode)
                                     let backend: ExportRGBA64Backend = ExportRunConstruction.libavBackend(for: job)
                                     backendBox.backend = backend
                                     // The plan's name, labelled as the plan's name: the encoder this backend actually opens is recorded at the
                                     // open and printed with its verdict in the encoder-attribution row (in2-export-plan-encoder-01).
                                     ExportAsSeenAction.diagRow("encoder", "encoder start: backend created plan_codec=\(job.profile.encoderName) output=\(job.output.final) colour=\(String(describing: job.colour.mapping.codecContext))")
                                     // Resolve the run's wire plan here, on the background queue: ONE stat-pinned read of the
                                     // source's own pts (gor_export_video_pts) under the capture's file identity, then the wire
                                     // timeline anchored on the plan's first pts. A failure is stored typed: the reset emit and
                                     // the plan leg refuse, the run never starts with an invented plan. The backend itself still
                                     // exists: its own failure paths own the encode errors.
                                     if let libav = backend as? ExportLibavBackend, let id = sourceIdentity {
                                         do {
                                             let plan = try libav.sourcePtsPlan(path: job.source.path, identity: id)
                                             let tl = try plan.wireTimeline(clock: .rebasedToStart(num: plan.anchor.num, den: plan.anchor.den))
                                             planBox.store(plan, tl)
                                             ExportAsSeenAction.diagRow("plan-read", "source pts plan read ok: entries=\(plan.entries.count)")
                                         } catch {
                                             planBox.storeFailure("\(error)")
                                             ExportAsSeenAction.diagRow("plan-read", "source pts plan read failed: \(error)")
                                         }
                                     } else {
                                         let why = sourceIdentity == nil ? "the capture carries no source file identity to pin the plan read to" : "the encode backend is not the libav backend (\(type(of: backend)))"
                                         planBox.storeFailure(why)
                                         ExportAsSeenAction.diagRow("plan-read", "the encode backend cannot read the source pts plan: " + why)
                                     }
                                     return backend
                                     #else
                                     ExportAsSeenAction.diagRow("encoder", "no encoder backend: the libav provider is not compiled in")
                                     return nil   // no encoder provider compiled in: the runner's typed .notConnected
                                     #endif
                                 },
                                 makeFeed: nil,
                                 makeRenderFeed: {
                                     // The new job's own producer (199el item 1): a hidden second mpv instance renders the planned frames with the captured look. Runs on the background queue after
                                     // makeBackend (so the plan is resolved) and before the runner is built. The feed goes through the same counting wrapper as every feed (percent, ETA, 1 Hz row).
                                     // Every refusal is one text: the diag row and the terminal refusal carry the same words (199eo item 5).
                                     renderReason.set(nil)
                                     func refuse(_ why: String) -> ExportRGBA64FrameFeed? { renderReason.set(why); ExportAsSeenAction.diagRow("render-plan", "refused: " + why); return nil }
                                     let plan: ExportSourcePtsPlan
                                     do {
                                         plan = try planBox.with { st in
                                             if case .failed(let why) = st { throw ExportRunPlanError.unreadable("the source pts plan read failed: \(why)") }   // the 15:05 driver run printed only "was not resolved": the stored cause is named now
                                             guard case .resolved(let p, _) = st else { throw ExportRunPlanError.unreadable("the source pts plan was not resolved (the backend never stored a plan or a failure: the encoder row says whether a libav backend was created)") }
                                             return p
                                         }
                                     } catch { return refuse("\(error)") }
                                     // The run context is the capture's own verified context (the fence's own definition of it); a capture without one never got here (verifyStored refuses).
                                     guard let id = sourceIdentity, let run = ExportProducerRunContext(capture: capture) else {
                                         return refuse("no source identity or no verified run context on the capture")
                                     }
                                     // The wire clock is per run: 1/1_000_000 when the plan is exact in it, else 1/L over the plan's own denominators (a 1/600 QuickTime recording is not whole microseconds).
                                     let ticks: (pts: [Int64], durations: [Int64?])
                                     let runTimeBase: ExportTimeBase
                                     do {
                                         runTimeBase = try ExportMpvLook.feedTimeBase(for: plan, preferred: feedTimeBase)
                                         ticks = try ExportMpvLook.ticks(from: plan, timeBase: runTimeBase)
                                     } catch { return refuse("the plan does not convert exactly to a feed time base: \(error)") }
                                     if let last = plan.entries.last {
                                         let prevDur: Double? = plan.entries.count > 1 ? Double(last.ptsNum) / Double(last.ptsDen) - Double(plan.entries[plan.entries.count - 2].ptsNum) / Double(plan.entries[plan.entries.count - 2].ptsDen) : nil
                                         let dur: Double? = last.durationNum.flatMap { n in last.durationDen.map { Double(n) / Double($0) } } ?? prevDur
                                         let first = Double(plan.entries[0].ptsNum) / Double(plan.entries[0].ptsDen)
                                         progressBox.setVideoSeconds(dur.map { Double(last.ptsNum) / Double(last.ptsDen) + $0 - first })
                                     }
                                     ExportAsSeenAction.diagRow("render-plan", "feed time base \(runTimeBase.num)/\(runTimeBase.den) frames=\(plan.entries.count)")
                                     // The render instance renders the look at job.raster itself, up or down from the source (ExportMpvProcessSource window screenshot): mpv's scaler, then photon-grain at the export size.
                                     ExportAsSeenAction.diagRow("render-plan", "render raster \(job.raster.w)x\(job.raster.h) from source \(job.source.width)x\(job.source.height) (scaled by mpv in the render instance)")
                                     // The playing mpv's vf and cscale read at capture time (no script runs in the render instance); none = refuse by name, never a default.
                                     guard let playing = stash.playingState(for: job.source.path) else {
                                         return refuse("the playing mpv's scripts, script-opts, vf and cscale were not read (or moved during the capture)")
                                     }
                                     // Grain clock (199eo item 2). Rate: photon-grain's own rule over the plan's frame rate (rate = fps, fps * 0.75 below 5), because the playing script's rate is 24 until its feed reports the
                                     // film's fps (the 13:57 capture read 24 on a 60 fps file). Offset: the snapshot's anim_offset (the playing script's value at capture; scene cuts move it later). Neither is part of the look
                                     // pin. A look with a GR_ANIM_BUCKET and no anim_offset in the snapshot is refused by name. A look without a bucket gets no clock.
                                     let grainScript = capture.look.scripts["photon-grain"] ?? [:]
                                     let hasBucket = (capture.look.properties["glsl-shader-opts"] ?? "").contains("GR_ANIM_BUCKET")
                                     var grainRate = 0.0, grainOffset = 0.0
                                     if hasBucket {
                                         let span = plan.entries.count > 1 ? Double(plan.entries[plan.entries.count - 1].ptsNum) / Double(plan.entries[plan.entries.count - 1].ptsDen) - Double(plan.entries[0].ptsNum) / Double(plan.entries[0].ptsDen) : 0
                                         guard span > 0 else { return refuse("the plan has no frame span to derive the grain rate from") }
                                         guard let o = grainScript["anim_offset"].flatMap({ Double($0) }), o.isFinite else { return refuse("the look carries a grain bucket but the snapshot has no grain offset (anim_offset)") }
                                         grainRate = ExportMpvLook.grainRate(fps: Double(plan.entries.count - 1) / span); grainOffset = o
                                     }
                                     ExportAsSeenAction.diagRow("render-plan", "grain clock rate=\(grainRate) (plan fps rule) offset=\(grainOffset) (snapshot) snapshotRate=\(grainScript["anim_rate"] ?? "none")")
                                     let cfg = ExportMpvProcessSource.Config(mpvPath: mpv.mpvPath, configDir: mpv.configDir, scriptOpts: [], ptsTicks: ticks.pts,
                                                                             durationTicks: ticks.durations, timeBase: runTimeBase, keepProbeFrame: ProcessInfo.processInfo.environment["GOR_EXPORT_KEEP_PROBE"] == "1", playing: playing, grainRate: grainRate, grainOffset: grainOffset)
                                     // Frame path (EXPORT-PLAN step 2): read once per run from the encode menu; "libmpv" never falls back to "png" (a missing or refusing libmpv fails the run by name).
                                     // The choice lives in ExportFrameSourceChoice (ExportLibmpvRenderSource.swift), outside this long ExportStartInputs expression (21:15 build: the if/else here timed out the type checker).
                                     let source: ExportMpvFrameSource = ExportFrameSourceChoice.make(framePath: ExportSettings.framePath(from: ExportAsSeenAction.settingsBacking), config: cfg,
                                                                                                    mpvPath: mpv.mpvPath, diag: { ExportAsSeenAction.diagRow($0, $1) })
                                     let producer = ExportMpvRenderProducer(source: source, look: capture.look, mediaPath: job.source.path, timeBase: runTimeBase, sourceIdentity: id,
                                                                            expectedFrameCount: Int64(plan.entries.count), sourceVerdict: verdictKind, runContext: run,
                                                                            log: { ExportAsSeenAction.diagRow("render", $0) })
                                     return ExportCountingFrameFeed(wrapping: producer, box: progressBox)
                                 },
                                 fileSystem: PosixExportFileSystem(),
                                 admission: ExportAdmission(),
                                 requireVideoEndProof: true,
                                 copyProof: copyProof(for: backendBox),
                                 copyProofInterrupt: copyProofInterrupt(for: backendBox),
                                 resetTiming: { nil },
                                 onBytesWritten: { n in progressBox.noteBytes(n) },
                                 renderRefusalText: { renderReason.get() })
    }
}

// MARK: - ExportFrameChannelWiring
// App/ExportFrameChannelWiring.swift
// W-gdb-199eb-21 (PANELS): the launch-scoped frame-channel wiring. Owns ONE ExportFrameChannelFactory (one seal
// client per launch, so a request id is never issued twice) and the per-run context the renderer-side producers
// need (mint run id, contract, planned raster, readback handle — all taken on main at Start build time). The id
// blocks are the connection's own (PersistentEventConnection.sealQueryIdRange / sealDirtyQueryIdRange: the connection owns id
// allocation and its survey documents disjointness); replies reach the client through the connection's sealReplySink
// (consumed on the connection queue before the generic onLine chain). The controller fires invalidate on
// cancel/unload/reconnect/load change; every absent leg keeps the channel's fail-closed default.
// ExportHostProducers' producers are reused per request, not bound at factory init: the contract/raster/handle are
// per run (per load), the factory is per launch — binding them at init would serve a stale contract after a load
// change.
// Uses: ExportFrameChannelFactory, ExportHostProducers, ExportRendererReadbackAdapter, MPVCommand (id blocks)

final class ExportFrameChannelWiring {
    /// One run's bound context: everything the channel's renderer-side producers need that is only known at Start
    /// build time (on main). Written as ONE value under the lock before the factory composes the run's channel.
    private struct RunContext {
        let runId: String
        let contract: PhotonExportReadbackContract
        let raster: PhotonExportRaster
        let handle: PhotonExportReadbackHandle
        /// The present-session floor taken on main at Start build (nil = unreadable: the receipt book fails closed).
        let floor: PhotonPresentSessionFloor?
        /// The run's plan box (the wire timeline the channel's wire timing reads; frozen at backend creation).
        let planBox: ExportRunPlanBox
    }
    private final class CtxBox {
        let lock = NSLock()
        var ctx: RunContext?
        func with<R>(_ body: (RunContext?) throws -> R) rethrows -> R { lock.lock(); defer { lock.unlock() }; return try body(ctx) }
    }

    private let box = CtxBox()
    let factory: ExportFrameChannelFactory

    /// - settlement: the controller's ONE frame settlement tracker (its ACK/fail feeds are already bound in PPController).
    /// - ownerFence: the controller's live owner fence read (PPController.exportOwnerFence; safe off the owner queue).
    /// - now: monotonic clock for the seal budget.
    init(settlement: ExportFrameSettlement, ownerFence: @escaping () -> ExportProbeFence?,
         now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) {
        let box = self.box
        self.factory = ExportFrameChannelFactory(
            runId: { box.with { $0?.runId } },
            settlement: settlement,
            timeline: { box.with { $0?.planBox.timeline } },   // the SAME resolved timeline the run's reset line uses (factory contract)
            sealIdBlock: PersistentEventConnection.sealQueryIdRange, dirtyIdBlock: PersistentEventConnection.sealDirtyQueryIdRange,
            now: now,
            reservedAcquire: { identity, binding, withinDeadline in
                try box.with { ctx -> ExportReservedFrame? in
                    guard let ctx else { return nil }   // no run context bound: no renderer-state witness, frame refused
                    let adapter = ExportRendererReadbackAdapter(contract: ctx.contract, handle: ctx.handle)
                    return try ExportHostProducers.reservedAcquire(adapter: adapter, handle: ctx.handle)(identity, binding, withinDeadline)
                }
            },
            epochLegs: { binding, origin in
                box.with { ctx in
                    guard let ctx else { return nil }
                    return ExportHostProducers.epochLegs(ownerFence: ownerFence, raster: ctx.raster)(binding, origin)
                }
            },
            presentRecords: {
                box.with { $0?.handle.presentRecords() }   // nil (no run bound) or the handle's own nil (unreadable): never an empty stand-in
            },
            makePresentBook: { binding in
                box.with { ctx in
                    guard let ctx, let floor = ctx.floor, let epoch = binding.run.exportEpoch else { return nil }   // fail closed
                    return ExportPresentReceiptBook(runId: binding.run.runId, exportEpoch: epoch, sessionID: floor.sessionID,
                                                    sessionGeneration: floor.sessionGeneration, floorSequence: floor.lastSequence)
                }
            },
            ledgerConfirmsFor: { binding in
                box.with { ctx in
                    guard let ctx else { return { _ in false } }   // no run bound: the ledger confirms nothing
                    return ExportHostProducers.ledgerConfirmsFor(handle: ctx.handle)(binding)
                }
            })
    }

    /// The ExportStartInputs.makeFrameChannel shape for ONE run: binds the run's context (mint run id = the accepted
    /// load receipt's run id; contract + raster from the build; the handle taken on main) and then composes the
    /// channel from the controller's legs. Single-flight runs make the one-slot context safe.
    func makeFrameChannelProvider(runId: String, contract: PhotonExportReadbackContract, raster: PhotonExportRaster,
                                  handle: PhotonExportReadbackHandle, floor: PhotonPresentSessionFloor?,
                                  planBox: ExportRunPlanBox) -> (ExportControllerLegs) -> ExportFrameWireChannel? {
        { [box, factory] legs in
            box.lock.lock(); box.ctx = RunContext(runId: runId, contract: contract, raster: raster, handle: handle, floor: floor, planBox: planBox); box.lock.unlock()
            return factory.makeExportFrameChannel(legs: legs)
        }
    }

    /// The connection's sealReplySink body: true = the reply's request id belongs to the seal client and was consumed.
    func handleReply(_ obj: [String: Any]) -> Bool { factory.handleReply(obj) }
    /// Terminal invalidation: cancel, unload, reconnect, load change (the factory itself fires .epochChanged per new channel).
    func invalidate(_ why: ExportSealQueryRegistry.Invalidation) { factory.invalidate(why) }
}

// MARK: - ExportAsSeenAction.swift
// App/ExportAsSeenAction.swift
// Photon menu entries and the plan-only Export As Seen panel; nothing here starts an encode.
// Uses: AppKit, Foundation, AppDelegate, PPController, ScriptMessageHub, PhotonLookCapture, ExportAsSeenPreflight, ExportPanelModel, ExportPanelGate, ExportSettings, ExportMpvLook
// Engine: none

/// Read-only adapter from the running player to the Picture preflight. Inputs that the app cannot supply
/// (measured stream sizes, the Photon look snapshot) answer "not available": the panel then shows a typed refusal.
struct ExportAsSeenAction: ExportSnapshotAdapter {
    let controller: PPController?
    /// The composition root's source of the playing player's opened-file identity: the native host session's own
    /// open receipt (the descriptor the decoder reads through), converted field for field. Called on the main thread.
    /// nil = unwired: the playing identity stays unknown and the start fence refuses - never a fresh open of the path.
    var playingSourceIdentitySource: (() -> ExportFileIdentity?)? = nil
    static let gate = ExportPanelGate()
    static let settingsBacking = DefaultsBacking()

    /// Photon menu entries from the ExportMenu model through its pure surface sync: exactly one action (tag 7403) and one settings row (tag 7414) however often this runs,
    /// duplicates of those tags removed, every other item untouched and in order. Ownership is the verified tag, never a title.
    /// The action item opens only the plan-only panel (nothing starts an encode, Start stays disabled there); the model's encode-route reason is its tooltip.
    static func installMenu(in photonMenu: NSMenu, target: AppDelegate) {
        installedEncodeMenu = photonMenu   // arch-199ek 2c: run-state updates find the action/status rows by tag here
        // Owner spec (2026-11-26 22:05-22:15, re-stated 2026-11-28 00:35): the "encode" top-level menu is ONE page, no submenu inside it:
        // export, separator, dimmed settings, x264 x265, separator, resolutions, separator, gor crf 12..22. Rows come from the ExportMenu model
        // (settingsRows minus its leading "encode" parent row); they are placed directly in this menu. Every row this binding adds carries a tag, so a
        // second run removes exactly its own rows (idempotent), including the nested "encode" item (tag 7414) an earlier build installed.
        let model = ExportMenu(profile: ExportSettings.profile(from: settingsBacking), sourceHDR: nil, encodeRoute: .unavailable(reason: "no accepted encode route"),
                               framePath: ExportSettings.framePath(from: settingsBacking))
        let flatOption = 7416
        let owned: Set<Int> = [ExportMenuTags.action, ExportMenuTags.settingsSubmenu, ExportMenuTags.separatorCodec, ExportMenuTags.separatorResolution,
                               ExportMenuTags.separatorQuality, ExportMenuTags.settingsHeading, ExportMenuTags.separatorFramePath, flatOption]
        for old in photonMenu.items where owned.contains(old.tag) { photonMenu.removeItem(old) }
        let keys = ["codec": ExportSettings.codecKey, "resolution": ExportSettings.resolutionKey, "quality": ExportSettings.qualityKey,
                    "framepath": ExportSettings.framePathKey, "speed": ExportSettings.speedKey]
        for row in model.settingsRows.dropFirst() {
            let entry: NSMenuItem
            switch row.kind {
            case .separator:
                entry = NSMenuItem.separator()
            case .action:
                // Always clickable: it opens the panel, which states the typed reason Start cannot run (never a dead menu item).
                // The row model's disabledReason assumes an absent encode route; the route IS composed at the composition root
                // (installExportComposition) and the panel gates Start on the live capability state, so the tooltip says what the
                // click does - never "export is not available" while an export can in fact start from that click.
                entry = NSMenuItem(title: row.title, action: #selector(AppDelegate.menuExportAsSeen), keyEquivalent: "")
                entry.target = target; entry.toolTip = "Opens the export panel; Start is gated by the capability state shown there."
            case .heading, .status:
                entry = NSMenuItem(title: row.title, action: nil, keyEquivalent: "")
                entry.isEnabled = false
            case .option, .settingsSubmenu:
                guard let rep = row.representedValue, let dot = rep.firstIndex(of: "."), let key = keys[String(rep[..<dot])] else { continue }
                entry = NSMenuItem(title: row.title, action: #selector(SettingsMenuHandler.choose(_:)), keyEquivalent: "")
                entry.target = SettingsMenuHandler.shared; entry.representedObject = [key, String(rep[rep.index(after: dot)...])]
                entry.state = row.isChecked ? .on : .off; entry.isEnabled = row.isEnabled; entry.toolTip = row.disabledReason
            }
            entry.tag = row.tag == 0 ? flatOption : row.tag
            photonMenu.addItem(entry)
        }
    }

    /// Drains the C bridge's in-memory encoder log ring into the export rows (same capped intake), in chunks that stay under the per-row cap. Any thread.
    static func logEncoderLog(_ stage: String) {
        // The bridge's own stage timers for this window: sws (CPU colour conversion) and mux (container write), so the
        // frame loop's "encode" number can be split into what it is actually made of. The frame loop drains those counters
        // and publishes the window; this row reads the published window and never drains, so both rows show the same numbers.
        if let w = ExportStageCostSnapshot.last(), w.frames > 0 {
            let n = Double(w.frames)
            diagRow("encoder-cost", String(format: "[%@] frames=%lld ms/frame: sws=%.1f mux=%.1f", stage, w.frames, w.swsMs / n, w.muxMs / n))
        } else {
            diagRow("encoder-cost", String(format: "[%@] frames=0 ms/frame: sws=- mux=- stage-frames=none (the frame loop has not published a window yet)", stage))
        }
        let (text, dropped) = ExportRunConstruction.drainEncoderLog()
        guard !text.isEmpty || dropped > 0 else { return }
        var chunk = "", n = 0
        func flush() { if !chunk.isEmpty { n += 1; diagRow("encoder-log", "[\(stage) \(n)] dropped=\(dropped) | " + chunk); chunk = "" } }
        for line in text.split(separator: "\n", omittingEmptySubsequences: true) {
            if chunk.utf8.count + line.utf8.count > 12000 { flush() }
            chunk += (chunk.isEmpty ? "" : " / ") + line
        }
        if chunk.isEmpty && dropped > 0 { chunk = "(no new text)" }
        flush()
    }
    /// Full preflight outcome as one row: the plan (or the typed refusal with its cause), the missing list and the capture's target-trc. Called once per click, off main.
    private static func logPlan(_ r: ExportPreflightResult) {
        var p: [String] = []
        if let j = r.job {
            p.append("plan ok: codec=\(j.profile.encoderName) quality=\(String(describing: j.profile.quality)) mux=.\(j.mux.ext) raster=\(j.raster.w)x\(j.raster.h) output=\(j.output.final) rate=crf-only diskFloorBytes=\(ExportBudget.diskFloorBytes)")
            p += j.notes.map { "note: " + $0 }
        } else if let rf = r.refusal {
            p.append("plan refused: \(String(describing: rf))")
        } else {
            p.append("no plan and no refusal reported")
        }
        p.append("missing: [" + r.missing.joined(separator: "; ") + "]")
        if let c = r.capture {
            p.append("capture: path=\(c.mediaPath) target-trc=\(c.look.properties["target-trc"] ?? "<absent>") producerRunVerified=\(c.producerRunVerified) exportEpoch=\(c.exportEpoch.map(String.init) ?? "nil") raster=\(String(describing: c.raster))")
        } else {
            p.append("capture: nil")
        }
        diagRow("plan", p.joined(separator: " | "))
    }
    /// The final colour evidence (after the transfer verdict passed): tag verdict, decoded probe, render path and the strict-default flags.
    private static func logColour(_ e: ExportColourEvidence) {
        let sig = e.decodedSignal
        diagRow("colour", "sourceTag=\(sig?.sourceTag ?? "<none>") mpvTrc=\(sig?.transfer ?? "<none>") verdict=\(String(describing: ExportColourEvidence.transferVerdict(sourceTag: sig?.sourceTag, mpvTRC: sig?.transfer))) decodedSignal=\(String(describing: sig))")
    }
    /// The capability state as the panel sees it: each absent leg with its reason, then startCapable.
    static func capabilityText(_ c: ExportCapability) -> String {
        let absent = c.absentLegs
        return (absent.isEmpty ? "all legs present" : "not ready: " + absent.map { "\($0.name) (\($0.reason))" }.joined(separator: "; ")) + "; startCapable=\(c.startCapable)"
    }

    /// Lane E skeleton: the composition root installs the real Start provider through here. The provider runs
    /// outside every controller lock (ExportStartCoordinator); until the cached capability snapshot is
    /// start-capable (all four legs present, Lane A amendment) AND the root supplies the real builder (the
    /// lanes' parts), it answers nil and Start keeps its typed .noProvider: fail-closed, never a static ready.
    static func installStartProvider(on controller: PPController, capability: ExportCapabilitySource,
                                     build: ((ExportPreflightResult) -> ExportStartInputs?)? = nil) {
        // The same source the provider gates on is shared with the controller: the panel's capability read
        // (PPController.exportCapabilitySnapshot) then sees the bound legs, never a parallel unbound answer.
        controller.exportCapabilitySource = capability
        controller.exportStartProvider = { result in
            let snap = capability.cachedSnapshot
            guard snap.startCapable, let build = build else {
                ExportAsSeenAction.diagRow("start-refused", "no start provider answer: build installed=\(build != nil) \(capabilityText(snap))")
                return nil
            }
            let inputs = build(result)
            if inputs == nil { ExportAsSeenAction.diagRow("start-refused", "the start inputs were not built (see the start-inputs row)") }
            return inputs
        }
    }

    /// encode > export: the preflight runs off the main thread with a timeout; a ready plan starts the export directly, otherwise the panel shows the plan or the typed refusal.
    static func present(controller: PPController?) {
        guard gate.begin() else { note("busy", "export click ignored: a previous export panel or preflight is still open", controller: controller); return }
        note("open", "export requested from the encode menu; preflight running", controller: controller, hud: "encode: preparing...", stickyHUD: true)
        // Re-read the lanes' bound evidence off-main while the preflight runs; the panel reads the cached
        // snapshot when the preflight answers (E's refresh step, adapted: the root owns the source; refresh is
        // on the protocol - an UnboundExportCapability delivers its no-I/O snapshot inline).
        controller?.exportCapabilitySource?.refresh { _ in }
        let profile = ExportSettings.profile(from: settingsBacking)
        var adapter = ExportAsSeenAction(controller: controller)
        // The start fence's playing-source identity: the native host's open receipt for the current session,
        // converted field for field; nil (no native engine, no session, unwired) keeps the fence refusing. Read on main.
        adapter.playingSourceIdentitySource = {
            MainActor.assumeIsolated { (NSApp.delegate as? AppDelegate)?.goravHostForAppGate?.activeSourceOpenReceipt() }.map { ExportFileIdentity(openReceipt: $0) }
        }
        // W-gdb-199eb-20: record the preflight's colour probe and measured inventory for the Start build's
        // contract (the build runs on main, where no probe/IO is allowed); forwarding is otherwise verbatim.
        let recordingAdapter = ExportStartRecordingAdapter(base: adapter)
        ExportAsSeenPreflight.runAsync(adapter: recordingAdapter, profile: profile, timeoutSeconds: 8, onColourEvidence: { logColour($0) }) { result in
            logPlan(result)
            // The preflight has recorded its colour evidence: refresh the capability (the evidence legs recompute) and decide in the refresh callback, so Start works on the first click.
            let decide: (ExportCapability) -> Void = { _ in
            defer { gate.end() }
            // The capability state comes from the player's typed seam read, taken after the refresh above (ruling 2026-11-26: never a "ready" impression).
            let capability = controller?.exportCapabilitySnapshot() ?? UnboundExportCapability(providerAssigned: false).cachedSnapshot
            // The capability state comes from the player's typed seam read (ruling 2026-11-26: the real state,
            // never a "ready" impression). No player = the unbound default with nothing assigned.
            diagRow("capability", capabilityText(capability))
            let model = ExportPanelModel(result: result, capability: capability)
            // The export item is the Start: a ready plan (plan present and the capability start-capable) starts at once, with no second click. Anything else shows the panel with its
            // typed reasons and a disabled Start button (never a dead menu item).
            var choice = NSApplication.ModalResponse.alertSecondButtonReturn
            if !model.startEnabled {
                DispatchQueue.main.async { controller?.spineUI.setEngineRefusalHUD(nil) }   // the panel replaces the preparing line
                note("panel", model.lines.joined(separator: " | "), controller: controller)
                let alert = NSAlert()
                alert.messageText = model.title
                alert.informativeText = model.lines.joined(separator: "\n")
                alert.addButton(withTitle: "Close")
                let start = alert.addButton(withTitle: model.startTitle)
                start.isEnabled = false
                choice = alert.runModal()
            }
            // Start (the second button): the intent goes through the controller's typed seam only - the App never
            // sees the owner queue, wire lines, backend factory, source or runner. Both answers are typed: the
            // decision at call time, and the terminal outcome, which arrives on the controller's background queue
            // and is delivered back on main here.
            guard choice == .alertSecondButtonReturn else { note("dismissed", "export panel closed without Start", controller: controller); return }
            let decision = controller?.exportStartFromPanel(result: result, onTerminal: { terminal in
                DispatchQueue.main.async { ExportAsSeenAction.presentTerminal(terminal, controller: controller) }
            }) ?? .noProvider
            if decision == .started {
                note("started", "export run started: output=\(result.job?.output.final ?? "<none>")", controller: controller, hud: "encode running", stickyHUD: true)
                updateEncodeRunState(running: true, status: "encode running")
                setEncodeProgressActive(true); resetEncodeProgressThrottle()
            } else {
                ExportAsSeenAction.presentStartDecision(decision, controller: controller)
            }
            }
            // The capability read rides the lanes' serial compute queue (BoundExportCapability.refresh): an evidence
            // reader that hangs there (the encoder artifact hash carries a 120 s budget)
            // would otherwise hold the panel, the gate and every later click forever with no sign of life (owner session
            // 20261128-032817: the preflight answered, no panel or log ever followed). The delivered snapshot is only a
            // freshness pass - decide re-reads the I/O-free cache itself - so a bounded wait keeps first-click Start when
            // the refresh is healthy and falls back to the cached (fail-closed) state when it is not.
            if let source = controller?.exportCapabilitySource {
                let delivered = ExportOnceFlag()
                source.refresh { snap in if delivered.claim() { decide(snap) } }
                DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                    if delivered.claim() {
                        note("panel-degraded", "the capability refresh did not answer in 4 s; the panel shows the last computed state", controller: controller)
                        decide(source.cachedSnapshot)
                    }
                }
            } else { decide(UnboundExportCapability(providerAssigned: false).cachedSnapshot) }
        }
    }

    /// Live run state for the encode menu (arch-199ek item 2c): set when a run starts, cleared at its terminal
    /// outcome. Written on main only (the decide closure and the terminal delivery both run there); the menu rows
    /// carry the verified tags, never title matching.
    private(set) static var encodeMenuRun: String?
    static weak var installedEncodeMenu: NSMenu?

    /// The menu half of a run-state change: the action row flips between "export" and "stop export"; while running,
    /// one dimmed status row (tag 7417) sits under it; the rest of the 2026-11-26 22:15 layout is untouched.
    static func updateEncodeRunState(running: Bool, status: String?) {
        encodeMenuRun = running ? (status ?? "encode running") : nil
        guard let menu = installedEncodeMenu else { return }
        if let old = menu.items.first(where: { $0.tag == ExportMenuTags.runStatus }) { menu.removeItem(old) }
        guard let action = menu.items.first(where: { $0.tag == ExportMenuTags.action }) else { return }
        action.title = running ? ExportMenu.stopExportTitle : ExportMenu.exportTitle
        if running {
            let row = NSMenuItem(title: encodeMenuRun ?? "encode running", action: nil, keyEquivalent: "")
            row.isEnabled = false
            row.tag = ExportMenuTags.runStatus
            menu.insertItem(row, at: menu.indexOfItem(withTag: ExportMenuTags.action) + 1)
        }
    }

    /// Live text of the running export (arch-199ek item 2b): the sticky HUD line and the dimmed menu status row
    /// carry the same string; called at most once per second by the progress sink.
    static func updateEncodeRunStatus(_ status: String) {
        // Main only: the run start, the throttled progress delivery and the terminal all reach this on main,
        // which keeps the encodeMenuRun writes main-confined as the state comment above requires.
        guard encodeMenuRun != nil else { return }
        encodeMenuRun = status
        installedEncodeMenu?.items.first(where: { $0.tag == ExportMenuTags.runStatus })?.title = status
    }

    /// arch-199ek 2b progress sink: callable from any thread (the producer feed thread and the runner's sink
    /// thread), throttled to one emission per second under its own lock. One emission formats the owner's line
    /// ("encode 37% · 12:04 left · 1.2 GB": percent and ETA from frames when the planned count is known, bytes
    /// always) and delivers it on main as the sticky HUD line, the dimmed menu status row and one gor_diag
    /// export-lifecycle row (stage "progress"). A delivery that lands after the run's terminal is dropped.
    private static var progressThrottle = (lock: NSLock(), lastEmit: 0.0)
    private static var progressEmits = 0   // guarded by progressThrottle.lock
    /// Guarded by progressThrottle.lock. shown: the all-frames-handed-over row was emitted (once per run, never dropped by the 1 Hz throttle);
    /// since: the uptime of that row, so the terminal can log how long the tail (encoder flush, mux close, file check) took.
    private static var progressTail: (shown: Bool, since: Double?) = (false, nil)
    private static var progressActive = (lock: NSLock(), value: false)
    static func setEncodeProgressActive(_ active: Bool) { progressActive.lock.lock(); progressActive.value = active; progressActive.lock.unlock() }
    static func resetEncodeProgressThrottle() { progressThrottle.lock.lock(); progressThrottle.lastEmit = 0; progressTail = (false, nil); progressThrottle.lock.unlock() }
    static func updateEncodeProgress(_ s: ExportRunProgressSnapshot, controller: PPController?) {
        progressThrottle.lock.lock()
        let now = ProcessInfo.processInfo.systemUptime
        // All frames handed to the encoder is not the end of the run: the encoder still flushes its lookahead, the muxer closes and the written
        // file is decoded and checked. That row is emitted once even inside the 1 Hz window, so the last update is never a stale percent.
        let allHandedOver = s.plannedFrames > 0 && s.framesWritten >= s.plannedFrames
        let firstTail = allHandedOver && !progressTail.shown
        guard firstTail || now - progressThrottle.lastEmit >= 1.0 else { progressThrottle.lock.unlock(); return }
        if firstTail { progressTail = (true, now) }
        let tailSince = progressTail.since
        progressEmits += 1; let drainNow = progressEmits % 30 == 0   // every 30 s of progress: keep the ring's text on disk if the app dies mid-run
        progressThrottle.lastEmit = now
        progressThrottle.lock.unlock()
        if drainNow { DispatchQueue.global(qos: .utility).async { logEncoderLog("running") } }
        var text = "encode"
        if s.plannedFrames > 0 {
            // Weighted progress: the frames handed over and the tail (x265 draining its lookahead, the muxer closing, the
            // file check decoding the output) are one model, so the percent keeps moving through the tail and the ETA is the
            // same arithmetic seen from the other side. 100 stays the terminal's number (owner 2026-11-30 04:08); a running
            // row is displayed below it. The tail share is measured at every published terminal and reused here.
            let perFrame = s.framesWritten > 0 ? s.elapsedSeconds / Double(s.framesWritten) : 0
            let model = ExportProgressModel(plannedFrames: s.plannedFrames,
                                            tail: .init(seconds: ExportProgressModel.tailEstimate(framesSeconds: s.elapsedSeconds)))
            let reading = model.reading(framesHandedOver: s.framesWritten, secondsPerFrame: perFrame,
                                        tailElapsed: tailSince.map { now - $0 } ?? 0)
            text += " \(min(99, Int(reading.percent.rounded(.down))))%"
            if allHandedOver { text += " · finishing: encoder flush and file check" }
            if let eta = reading.etaSeconds, eta >= 1 {
                let left = Int(eta.rounded())
                text += " · " + (left >= 3600 ? "\(left / 3600)h " + String(format: "%02d", (left % 3600) / 60) + "m" : "\(left / 60):" + String(format: "%02d", left % 60)) + " left"
            }
        }
        text += " · " + formatEncodeBytes(s.bytesWritten)
        DispatchQueue.main.async {
            progressActive.lock.lock(); let active = progressActive.value; progressActive.lock.unlock()
            guard active else { return }
            note("progress", text + " | frames \(s.framesWritten)/\(s.plannedFrames) bytes \(s.bytesWritten) elapsed \(String(format: "%.1f", s.elapsedSeconds)) s", controller: controller, hud: text, stickyHUD: true)
            updateEncodeRunStatus(text)
        }
    }

    private static func formatEncodeBytes(_ n: Int64) -> String {
        let gb = Double(n) / 1_073_741_824
        if gb >= 0.05 { return String(format: "%.1f GB", gb) }
        let mb = Double(n) / 1_048_576
        if mb >= 1 { return String(format: "%.0f MB", mb) }
        return "\(n) B"
    }

    private final class ExportOnceFlag {
        private let lock = NSLock(); private var taken = false
        func claim() -> Bool { lock.lock(); defer { lock.unlock() }; if taken { return false }; taken = true; return true }
    }

    /// One structured row in this player's gor_diag.log (kind=export-lifecycle) and an optional HUD line for an
    /// export lifecycle point. The diag row rides the existing DiagSessionSink (admitted per-player sink, tagged,
    /// dropped - never fatal - when the sink is unavailable); the HUD line rides the existing spineUI channels:
    /// transient showPhotonHUD for started/terminal, the separate-lifetime engine-refusal line for refusals.
    private struct ExportLifecycleRow: Encodable { let kind: String; let stage: String; let detail: String }
    /// Per-row detail cap: rows go into the existing capped gor_diag intake (20 MiB, head+tail), so one row is bounded and nothing else is added to disk.
    static let diagDetailCap = 16384
    /// One export-lifecycle row, full text (nothing redacted), cut only at diagDetailCap with the original size named. Callable from any thread.
    /// The gor_diag sink drops a row when it is unavailable (no capture, refused admission, drained, cap compaction); a low-rate row then goes to the
    /// existing app row seam (app.log) instead, so an export is never silent in the bundle. The 1 Hz progress row passes fallback: false (droppable).
    static func diagRow(_ stage: String, _ detail: String, fallback: Bool = true) {
        var d = detail
        if d.utf8.count > diagDetailCap {
            d = String(decoding: Array(d.utf8.prefix(diagDetailCap)), as: UTF8.self) + " ...[cut at \(diagDetailCap) B, \(detail.utf8.count) B total]"
        }
        guard let data = try? JSONEncoder().encode(ExportLifecycleRow(kind: "export-lifecycle", stage: stage, detail: d)) else { return }
        let row = data + Data("\n".utf8)
        if ExportHeadlessDriver.requested { FileHandle.standardError.write(row) }   // the headless driver's run has no log reader: every export row goes to stderr as well
        if !DiagSessionSink.append(row), fallback { _ = SessionLogPaths.appendAppRow(row) }
    }
    static func note(_ stage: String, _ detail: String, controller: PPController?, hud: String? = nil, stickyHUD: Bool = false) {
        diagRow(stage, detail, fallback: stage != "progress")
        guard let hud = hud else { return }
        DispatchQueue.main.async {
            if stickyHUD { controller?.spineUI.setEngineRefusalHUD(hud) } else { controller?.spineUI.showPhotonHUD(hud) }
        }
    }

    /// A Start decision that did not start a run, surfaced typed (never silent).
    private static func presentStartDecision(_ decision: ExportStartOperation.Decision, controller: PPController?) {
        let text: String
        switch decision {
        case .started: return
        case .alreadyRunning: text = "An export is already running."
        case .tearingDown: text = "The previous export is still being torn down; try again when it has finished."
        case .noPlan: text = "There is no plan to run."
        case .noProvider: text = "The export pipeline is not connected yet (no provider)."
        }
        note("refused", text, controller: controller, hud: "export refused: " + text, stickyHUD: true)
        let alert = NSAlert()
        alert.messageText = "Export not started"
        alert.informativeText = text
        alert.addButton(withTitle: "Close")
        _ = alert.runModal()
    }

    /// The run's typed terminal outcome; the controller's callback arrives on its background queue and the caller
    /// of exportStartFromPanel delivers it here on main.
    private static func presentTerminal(_ terminal: ExportStartOperation.Terminal, controller: PPController?) {
        var text: String
        var revealPath: String?
        switch terminal {
        case .refused(let r): text = "Export refused: \(String(describing: r))"
        case .cancelledBeforeRun: text = "Export was cancelled before it ran; nothing was published."
        case .finished(.published(let path, let bytes)):
            text = "Export done: \(path) (\(bytes) B written)"
            revealPath = path
        case .finished(.stopped(let reason, let partial, let bytes)):
            text = "Export stopped (\(String(describing: reason))), \(bytes) B written; nothing published."
            if let partial = partial { text += " Partial file kept at: \(partial)"; revealPath = partial }
        case .finished(.failed(let failure, let partial, let bytes)):
            text = "Export failed: \(String(describing: failure)) (\(bytes) B written)."
            if let partial = partial { text += " Partial file kept at: \(partial)"; revealPath = partial }
        }
        note("terminal", text, controller: controller, hud: text)
        // The receipt row: the identity of what made this file, on every run (published, stopped or failed). Stored and
        // unprinted was the 2026-12-19 failure mode; this is the print.
        if let line = ExportReceiptLines.provider() { diagRow("receipt", line) }
        // The plan's codec and the codec the backend opened, side by side with the verdict (in2-export-plan-encoder-01):
        // a reader never has to take the plan for what opened. RED names the field that disagreed.
        if let attribution = ExportEncoderAttributionLog.last() { diagRow("encoder-attribution", attribution.row) }
        progressThrottle.lock.lock(); let tailSince = progressTail.since; progressThrottle.lock.unlock()
        if let t = tailSince {
            let tail = ProcessInfo.processInfo.systemUptime - t
            diagRow("render-tail", "seconds from the last frame handed to the encoder to the terminal: \(String(format: "%.1f", tail)) (encoder flush, mux close, file decode check)")
            // Only a published run teaches the next one: the tail share of the progress model comes from here.
            if case .finished(.published(_, _)) = terminal { ExportProgressModel.storeTailSeconds(tail) }
            if case .finished(.published(_, let publishedBytes)) = terminal {
                ExportSizeMeasurement.recordPublished(outputBytes: publishedBytes, sourceBytes: ExportBudget.sourceBytesForEstimate)
            }
        }
        // The encoder's own log (libav, x264, x265 stats), off main: now, and again after the backend closed (x264 prints its final stats at close).
        DispatchQueue.global(qos: .utility).async { logEncoderLog("terminal") }
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 3) { logEncoderLog("after close") }
        // The run is over: the preparing/progress sticky line clears and the encode menu returns to its idle layout
        // (arch-199ek 2c/2d). A refusal sticky from a START decision is untouched here; it still clears on publish only.
        controller?.spineUI.setEngineRefusalHUD(nil)
        setEncodeProgressActive(false)
        updateEncodeRunState(running: false, status: nil)
        // One alert per run end (arch-199ek 2d): done names the published path and offers Show in Finder; stopped and
        // failed name what was written and offer the partial file's location when one exists.
        let alert = NSAlert()
        alert.messageText = "Export"
        alert.informativeText = text
        alert.addButton(withTitle: "Close")
        if let reveal = revealPath {
            alert.addButton(withTitle: "Show in Finder")
            if alert.runModal() == .alertSecondButtonReturn {
                NSWorkspace.shared.selectFile(reveal, inFileViewerRootedAtPath: "")
            }
        } else {
            _ = alert.runModal()
        }
    }

    func mediaFacts() -> ExportMediaFacts? {
        onMain {
            guard let c = controller, let p = c.currentPath else { return nil }
            // As seen: the render instance applies the playing mpv's video-crop ("WxH+X+Y"), so the picture it delivers is the crop's size, while
            // videoDisplayW/H keep the full frame on purpose (PPController: scan ownership). The seen size is decided here, once, so the raster sent
            // to the scripts (a7/a8), the source size, the plan raster and the render route all carry the same size. No crop, or one that does not fit, keeps the full frame.
            var w = c.videoDisplayW, h = c.videoDisplayH
            let crop = c.lastSourceCropValue
            if let m = crop.range(of: "^[0-9]+x[0-9]+", options: .regularExpression) {
                let wh = crop[m].split(separator: "x").compactMap { Double($0) }
                if wh.count == 2, wh[0] > 0, wh[1] > 0, wh[0] <= w, wh[1] <= h { w = wh[0]; h = wh[1] }
            }
            return ExportMediaFacts(path: p, durationSeconds: c.duration, displayWidth: w, displayHeight: h)
        }
    }

    func isLocalFile(_ path: String) -> Bool {
        guard path.hasPrefix("/") else { return false }
        let url = URL(fileURLWithPath: path)
        if (try? url.resourceValues(forKeys: [.isUbiquitousItemKey]).isUbiquitousItem) == true { return false }
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) && !isDirectory.boolValue
    }

    func fileIdentity(_ path: String) -> ExportFileIdentity? {
        let fd = open(path, O_RDONLY)
        guard fd >= 0 else { return nil }
        defer { close(fd) }
        var st = stat()
        guard fstat(fd, &st) == 0 else { return nil }
        let resolved = URL(fileURLWithPath: path).resolvingSymlinksInPath().path
        let (secNs, o1) = Int64(st.st_mtimespec.tv_sec).multipliedReportingOverflow(by: 1_000_000_000)
        let (mtimeNs, o2) = secNs.addingReportingOverflow(Int64(st.st_mtimespec.tv_nsec))
        guard !o1, !o2, mtimeNs > 0 else { return nil }
        return ExportFileIdentity(device: UInt64(st.st_dev), inode: UInt64(st.st_ino), bytes: Int64(st.st_size), mtimeNs: mtimeNs, resolvedPath: resolved)
    }

    /// The playing player's opened-file identity, read from the composition-injected source: the native host's own
    /// open receipt for the current session, converted field for field. A fresh open of the path is never a substitute:
    /// a replaced or re-linked file must fail the start fence. nil = no source wired or no receipt: the fence keeps refusing.
    func playingSourceIdentity() -> ExportFileIdentity? {
        guard let source = playingSourceIdentitySource else { return nil }
        return onMain { source() }
    }

    /// Measured stream sizes through the Picture owner's typed measureForExport (mimar ruling, 2026-11-26): App
    /// passes its OWN independent stat observation as the expected identity (never the inventory's self-report),
    /// primaryVideoIndex stays nil (primary unknown: no typed selected-video source exists for the planned file
    /// today - never the 0 constant), and the seconds budget (6) is the measurement/probe budget only, owned here.
    /// Typed refusals (.sourceChanged/.probeUnavailable/.deadlineExceeded/.cancelled) are RETHROWN, never
    /// flattened to nil: the preflight maps each to its own refusal. nil answers only "App has no independent
    /// observation" (typed unknown). This measurement does not fill playingSourceIdentity. A result landing after
    /// the preflight's 150 s timeout is dropped as late by runAsync (never mistaken for done or cancelled).
    func streamInventory(for path: String) throws -> [ExportSourceStream]? {
        guard let observed = fileIdentity(path), observed.bytes >= 0 else { return nil }
        let expected = SourceIdentity(device: observed.device, inode: observed.inode, size: UInt64(observed.bytes), mtimeNanos: observed.mtimeNs)
        // ffprobe reads every packet: the budget grows with the file (6 s + 1 s per 250 MB, capped at 120 s; a large 1080p file overran the fixed 6 s).
        let budget = min(120.0, 6.0 + Double(observed.bytes) / 250_000_000.0)
        // The same pass measures how fast this volume actually reads: the verify budget downstream is derived from it
        // instead of assuming 1 s/MiB, which ended a legitimate verify on a slow disk as "time budget used up".
        let readStart = Date()
        let measured = try StreamInventoryProbe.measureForExport(path: path, expected: expected, primaryVideoIndex: nil, seconds: budget, cancel: InventoryCancel())
        ExportReadSpeed.record(bytes: max(0, observed.bytes), seconds: Date().timeIntervalSince(readStart))
        return measured
    }

    /// Captures the look from the running scripts: one token request over IPC, reply via client-message, 8 s cap. The request carries the host's
    /// accepted source identity (PPController.sourceSnapshot: session, opening, path); the reply must echo it, and the same snapshot must still
    /// hold after the reply. A pending or uncertain source is refused. A false send means the request was never written (released
    /// transport); a written line still cannot report socket failure (requested, awaiting reply).
    func lookSnapshot(for path: String, deadlineSeconds: Double, expectedEncodeRaster: PhotonEncodeRaster?) throws -> ExportLookCapture {
        guard let c = controller else { throw ExportRefusal.incompleteLook("no player to capture the look from") }
        let lookDispatch = PhotonLookCaptureDispatch(transport: c)
        let capture = PhotonLookCapture(send: { line in onMain { MainActor.assumeIsolated { lookDispatch.send(line) } } },
                                        source: { let s = c.sourceSnapshot(); return HostSourceSnapshot(pending: s.pending, session: s.session, opening: s.opening, path: s.path) })
        // Consumer latch (v12m): the accepted identity + producer receipt pair, bound through the host request
        // epoch (the receipt is the tagged accept-time query reply, never the observed property; the binding says
        // nothing about the producer load having settled at query time - floor hint only). The capture's caller fence re-checks
        // that the identity is still current at latch; a receipt observed under an older identity (late
        // observer) is a typed refusal, not a silent downgrade. No v12m peer or no epoch reply yet:
        // no latch — the capture runs explicit-unknown and admission must not upgrade (producerRunVerified=false).
        var acceptedIdentity: ExportAcceptedIdentity?
        if let pair = c.acceptedLoadAndReceipt(), let r = pair.receipt,
           let s = pair.identity.session, let o = pair.identity.opening, let p = pair.identity.path {
            let receipt = PhotonLoadReceipt(runId: r.runId, loadGen: r.loadGenKnown.map(PhotonLoadReceipt.LoadGen.known) ?? .unknown, loadPath: r.loadPath)
            try capture.latchProducerReceipt(receipt, forAcceptedIdentity: HostSourceSnapshot(pending: false, session: s, opening: o, path: p))
            acceptedIdentity = ExportAcceptedIdentity(session: s, opening: o, path: p)
        }
        let ownerAtRequest = c.exportOwnerSnapshot()   // label captured when the request is made, never re-read later
        ScriptMessageHub.setListener { capture.deliver(args: $0) }
        defer { ScriptMessageHub.setListener(nil) }
        // The declaration path comes from the same resolver the encoder leg reads (release set, then sibling Resources), never the mpv config dir.
        let declarationPath = GORResources.renderStackDeclarationSearchPath()
        // A control or render property that moves while the look is read refuses that capture ("... changed during capture"); the player settles
        // within a moment, so retry that one refusal up to 3 times inside the caller's deadline. Every other refusal stays immediate.
        let playingBefore = Self.readPlayingMpvState(c)
        let startedAt = Date()
        var attempt = 0
        var result: PhotonLookCaptureResult
        while true {
            attempt += 1
            let remaining = deadlineSeconds - Date().timeIntervalSince(startedAt)
            do {
                result = try capture.capture(deadlineSeconds: remaining, expectedPath: path, expectedRaster: expectedEncodeRaster, providerDeclarationPath: declarationPath)
                break
            } catch ExportRefusal.incompleteLook(let reason) where reason.contains("changed during capture") && attempt < 3 && Date().timeIntervalSince(startedAt) < deadlineSeconds - 1.5 {
                Thread.sleep(forTimeInterval: 0.25)
            }
        }
        let env = result.envelope
        // The playing mpv's own scripts, script-opts, vf and cscale, read before and after the capture: the same answer twice or nothing is recorded (the render route then refuses by name).
        let playingAfter = Self.readPlayingMpvState(c)
        ExportStartEvidenceStash.shared.recordPlaying(playingBefore != nil && playingBefore == playingAfter ? playingAfter : nil, path: path)
        // The capture's source identity: the native host's open receipt when a native session is playing the file, otherwise one fstat
        // of the loaded path at capture time. An mpv-engine session has no open receipt, so the stat is its identity. The fence re-reads
        // this same call, so the stored and the live capture carry the same value. nil only when the file cannot be opened (typed refusal).
        let lookCapture = ExportLookCapture(mediaPath: path, look: env.look, raster: env.raster, loadReceipt: env.loadReceipt,
                                            producerRunVerified: env.producerRunVerified, acceptedIdentity: acceptedIdentity, sourceIdentity: playingSourceIdentity() ?? fileIdentity(path),
                                            exportEpoch: env.epoch.map(Int64.init))
        // Pin source for the run lease: only a verified capture (run receipt + accepted identity) whose owner state did not move between request and reply
        // (same session, opening, path and connection epoch) and whose run id is the owner's receipt run id. Anything else publishes no pin: fail closed.
        if let ctx = ExportProducerRunContext(capture: lookCapture), let a = ownerAtRequest, let b = c.exportOwnerSnapshot(),
           a.session == b.session, a.opening == b.opening, a.path == b.path, a.connectionEpoch == b.connectionEpoch, b.receiptRunId == ctx.runId,
           ctx.identity == ExportAcceptedIdentity(session: b.session, opening: b.opening, path: b.path) {
            c.exportNotePin(ctx.lookPinSha256, runId: ctx.runId, capturedAt: a)   // the label captured at request time, unchanged (b only proved the owner did not move)
        }
        return lookCapture
    }

    /// One read of the playing mpv's render state over a fresh IPC client (the diagnostic's own pattern: IPCClient.queryBatch is synchronous, so never on the event queue, the poll, main or the
    /// shared command queue; the preflight runs this on its background queue). nil when any property is missing (ExportMpvPlayingState.read names it).
    static func readPlayingMpvState(_ c: PPController) -> ExportMpvPlayingState? {
        let client = IPCClient(path: c.ipcPath)
        func query(_ name: String) -> Any? {
            guard let bytes = try? JSONSerialization.data(withJSONObject: ["command": ["get_property", name]]), let command = String(data: bytes, encoding: .utf8) else { return nil }
            for line in client.queryBatch(command, timeout: 0.6) {
                guard let d = line.data(using: .utf8), let r = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any], r["error"] as? String == "success" else { continue }
                return r["data"]
            }
            return nil
        }
        do { return try ExportMpvPlayingState.read(query: query) }
        catch { diagRow("render-state", "playing mpv state not read: \(error)"); return nil }
    }

    /// The load serial of the run lease's observation snapshot (written on the connection queue, read as one whole value under the lease lock): no read of
    /// fileLoadedGeneration on main. nil when no load is observed. It is an observation, not a commit-owning lease.
    func playerGeneration() -> Int? { controller?.exportLease.current()?.generation }

    private func onMain<T>(_ f: () -> T) -> T { Thread.isMainThread ? f() : DispatchQueue.main.sync(execute: f) }

    /// Decoded source colour probe from the running player. The Engine station (PlayerColourProbeOperations) owns the query,
    /// the parsing and the owner-snapshot fence; the result is typed evidence bound to one accepted load, or nil (typed unknown).
    /// It is a host identity fence, never producer-settlement or opened-file proof.
    func colourEvidence(for path: String) -> ExportColourEvidence? {
        guard let c = controller else { return nil }
        // The Engine station owns property names, payload, request ids, the batch round trip, reply parsing and the owner-snapshot
        // fence (PlayerColourProbeOperations); this caller receives the typed evidence only and holds no property key or payload.
        return c.exportColourProbe.probe(requestedPath: path)
    }

    func freeBytes(near path: String) -> Int64? {
        let dir = URL(fileURLWithPath: path).deletingLastPathComponent()
        guard let v = try? dir.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]),
              let free = v.volumeAvailableCapacityForImportantUsage else { return nil }
        return free
    }

    func exists(_ path: String) -> Bool { FileManager.default.fileExists(atPath: path) }
}

/// UserDefaults behind the settings protocol.
final class DefaultsBacking: ExportSettingsBacking {
    func string(forKey key: String) -> String? { UserDefaults.standard.string(forKey: key) }
    func set(_ value: String?, forKey key: String) { UserDefaults.standard.set(value, forKey: key) }
}

/// Target of the export settings menu items: saves the choice and moves the checkmark within its group.
final class SettingsMenuHandler: NSObject {
    static let shared = SettingsMenuHandler()
    @objc func choose(_ sender: NSMenuItem) {
        guard let pair = sender.representedObject as? [String], pair.count == 2 else { return }
        ExportAsSeenAction.settingsBacking.set(pair[1], forKey: pair[0])
        // The encode page is flat: move the checkmark only within this option's own group (same settings key).
        sender.menu?.items.forEach { if let rep = $0.representedObject as? [String], rep.first == pair[0] { $0.state = $0 === sender ? .on : .off } }
    }
}

extension AppDelegate {
    /// encode > export: preflight, then a ready plan starts directly; otherwise the panel shows the typed refusal.
    /// While a run is in flight the row reads "stop export" and the click is the stop intent (arch-199ek item 2c):
    /// it goes through the controller's typed cancel seam only (runner.stop + source cancel, latched while starting).
    @objc func menuExportAsSeen(_ sender: NSMenuItem) {
        if ExportAsSeenAction.encodeMenuRun != nil {
            ExportAsSeenAction.note("stopping", "export stop requested from the encode menu", controller: controller)
            controller?.exportCancelFromPanel()
            return
        }
        ExportAsSeenAction.present(controller: controller)
    }
}


// MARK: - ExportHeadlessDriver.swift
// Test-only headless entry for Export As Seen (199ep). One command: a clip on disk -> the app's own preflight -> ExportStartAssembly.makeInputs -> ExportStartCoordinator/ExportStartOperation.production
// -> the second mpv instance (ExportMpvProcessSource) -> ExportMpvRenderProducer -> the libav encode backend -> a .mov next to the clip. It prints ONE result line on stdout and exits:
//   RESULT published path=<file> bytes=<n>                 exit 0
//   RESULT refused <typed text>                            exit 3   (preflight refusal, start decision, bind refusal, stopped or failed run)
//   RESULT timeout <seconds>                               exit 4
//   RESULT setup <text>                                    exit 2   (the driver could not be set up: no clip, no mpv, bad shader dir)
// Nothing here re-implements the pipeline: the only fakes are the things a running player supplies (the media facts, the colour probe, the look capture and the generation counter), and each is a
// fixed value for one synthetic clip. Everything else (file identity, stream inventory, free space) is ExportAsSeenAction's own code with no controller. Linux: not compiled (derlenmedi).
// Enabled only when GOR_EXPORT_HEADLESS_DRIVER names a file; AppDelegate.applicationDidFinishLaunching calls runIfRequested() first and returns when it answered true.
// Env: GOR_EXPORT_HEADLESS_DRIVER=<clip path> (required), GOR_DRIVER_MPV=<mpv binary> (default: the shipped vendor mpv), GOR_DRIVER_CONFIG_DIR=<mpv config dir> (default: the app's own writable config dir),
//      GOR_DRIVER_TIMEOUT=<seconds> (default 900), GOR_DRIVER_CODEC=x264|x265 (default x265).
// Uses: Foundation, CryptoKit, ExportAsSeenAction, ExportAsSeenPreflight, ExportStartAssembly, ExportStartCoordinator, ExportStartOperation, GORResources, AppDelegate.writableMPVConfigDir


/// The values a running player would supply, fixed for the synthetic clip. Each member that is not a fixed value forwards to ExportAsSeenAction (no controller), which is the app's own code.
struct ExportHeadlessAdapter: ExportSnapshotAdapter {
    let real = ExportAsSeenAction(controller: nil)
    let path: String
    let width: Int, height: Int, duration: Double
    let capture: (PhotonEncodeRaster?) -> ExportLookCapture
    let epoch: ExportLoadEpoch
    /// The identity of the clip as the driver opened it, read ONCE at setup. The driver has no player and no
    /// open receipt, so this is the closest thing it has to one: a fresh stat at fence time would compare the
    /// file with itself and could never fail the start fence, while a file replaced after setup must fail it.
    let openedIdentity: ExportFileIdentity?

    init(path: String, width: Int, height: Int, duration: Double,
         capture: @escaping (PhotonEncodeRaster?) -> ExportLookCapture, epoch: ExportLoadEpoch) {
        self.path = path
        self.width = width
        self.height = height
        self.duration = duration
        self.capture = capture
        self.epoch = epoch
        self.openedIdentity = ExportAsSeenAction(controller: nil).fileIdentity(path)
    }

    func mediaFacts() -> ExportMediaFacts? { ExportMediaFacts(path: path, durationSeconds: duration, displayWidth: Double(width), displayHeight: Double(height)) }
    func isLocalFile(_ p: String) -> Bool { real.isLocalFile(p) }
    func fileIdentity(_ p: String) -> ExportFileIdentity? { real.fileIdentity(p) }
    /// The driver has no player, so it declares the identity it opened at setup rather than re-statting the path:
    /// that is a statement of its own ("this is the file I opened"), not a stand-in for a player's receipt.
    func playingSourceIdentity() -> ExportFileIdentity? { openedIdentity }
    func streamInventory(for p: String) throws -> [ExportSourceStream]? { try real.streamInventory(for: p) }
    func lookSnapshot(for p: String, deadlineSeconds: Double, expectedEncodeRaster: PhotonEncodeRaster?) throws -> ExportLookCapture {
        guard p == path else { throw ExportRefusal.incompleteLook("the driver captures only its own clip") }
        return capture(expectedEncodeRaster)
    }
    func playerGeneration() -> Int? { 1 }
    func freeBytes(near p: String) -> Int64? { real.freeBytes(near: p) }
    func exists(_ p: String) -> Bool { real.exists(p) }
    /// An SDR BT.709 limited signal as mpv reports it for such a clip (mpv's own words: bt.709 primaries, bt.1886 transfer). The source tag is filled by the preflight from the real ffprobe inventory.
    func colourEvidence(for p: String) -> ExportColourEvidence? {
        ExportColourEvidence(decodedSignal: ExportDecodedSignal(primaries: "bt.709", transfer: "bt.1886", matrix: "bt.709", range: "limited"), loadEpoch: epoch)
    }
}

enum ExportHeadlessDriver {
    static var requested: Bool { !(ProcessInfo.processInfo.environment["GOR_EXPORT_HEADLESS_DRIVER"] ?? "").isEmpty }

    /// Returns true when the driver owns this launch (the caller then skips the normal app start). The work runs on a background queue: the adapter's real members dispatch to main.
    static func runIfRequested() -> Bool {
        guard requested else { return false }
        DispatchQueue.global(qos: .userInitiated).async { exit(run()) }
        return true
    }

    private static func say(_ line: String) { FileHandle.standardOutput.write(Data((line + "\n").utf8)); ExportAsSeenAction.diagRow("driver", line) }

    /// The look every driver run uses: ten F1 properties at their mpv defaults, one real user shader named photon-grain.glsl with a GR_ANIM_BUCKET parameter (so the render route's grain clock is
    /// exercised: the shader's output depends on the bucket the route sets per frame), and the grain script controls the route reads (anim_rate, anim_offset).
    static func fixedLook(shaderPath: String, shaderText: String, mpvBuild: String) throws -> PhotonLookSnapshot {
        func hex(_ s: String) -> String { SHA256.hash(data: Data(s.utf8)).map { String(format: "%02x", $0) }.joined() }
        let shaders = "[\"" + shaderPath.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\"]"
        let props: [String: String] = [
            "glsl-shaders": shaders, "glsl-shader-opts": "{\"photon-grain/GR_ANIM_BUCKET\":\"0.000000\"}",
            "gamma": "0", "target-peak": "auto", "video-crop": "", "video-rotate": "0", "video-aspect-override": "-1",
            "deinterlace": "false", "target-trc": "auto", "target-contrast": "auto",
        ]
        return try PhotonLookSnapshot(scripts: ["photon-grain": ["anim_rate": "60", "anim_offset": "0"]], properties: props,
                                      renderIdentity: PhotonRenderIdentity(mpvBuild: mpvBuild, providerLockSHA256: hex("gor-export-headless-driver"), scriptHashes: ["photon-grain": hex(shaderText)]))
    }

    static let shaderText = """
    //!PARAM GR_ANIM_BUCKET
    //!TYPE DYNAMIC float
    0.0

    //!HOOK OUTPUT
    //!BIND HOOKED
    //!DESC export headless driver look (bucket-dependent so the grain clock is visible)
    vec4 hook() {
        vec4 c = HOOKED_tex(HOOKED_pos);
        float b = mod(GR_ANIM_BUCKET, 16.0) / 16.0 * 0.04;
        return vec4(c.rgb * 0.9 + vec3(0.02 + b), c.a);
    }

    """

    static func run() -> Int32 {
        let env = ProcessInfo.processInfo.environment
        let path = URL(fileURLWithPath: env["GOR_EXPORT_HEADLESS_DRIVER"] ?? "").resolvingSymlinksInPath().path
        guard FileManager.default.isReadableFile(atPath: path) else { say("RESULT setup no readable clip at \(path)"); return 2 }
        let mpvPath = (env["GOR_DRIVER_MPV"].flatMap { $0.isEmpty ? nil : $0 }) ?? GORResources.vendor()?.appendingPathComponent("mpv/bin/mpv").path
        guard let mpvPath, FileManager.default.isExecutableFile(atPath: mpvPath) else { say("RESULT setup no executable mpv (GOR_DRIVER_MPV or the shipped vendor mpv)"); return 2 }
        guard let configDir = (env["GOR_DRIVER_CONFIG_DIR"].flatMap { $0.isEmpty ? nil : $0 }) ?? AppDelegate.writableMPVConfigDir() else { say("RESULT setup no mpv config dir"); return 2 }
        let timeout = Double(env["GOR_DRIVER_TIMEOUT"] ?? "") ?? 900
        let codec: ExportCodec = (env["GOR_DRIVER_CODEC"] ?? "x265") == "x264" ? .x264 : .x265

        let work = NSTemporaryDirectory() + "gor-driver-\(ProcessInfo.processInfo.processIdentifier)"
        let shaderPath = work + "/photon-grain.glsl"
        do {
            try FileManager.default.createDirectory(atPath: work, withIntermediateDirectories: true)
            try shaderText.write(toFile: shaderPath, atomically: true, encoding: .utf8)
        } catch { say("RESULT setup cannot write the driver shader: \(error)"); return 2 }
        let mpvBuild = "driver (the mpv at \(mpvPath))"
        let look: PhotonLookSnapshot
        do { look = try fixedLook(shaderPath: shaderPath, shaderText: shaderText, mpvBuild: mpvBuild) } catch { say("RESULT setup the fixed look is invalid: \(error)"); return 2 }

        guard let dims = clipFacts(path: path) else { say("RESULT setup the clip's size and duration could not be read"); return 2 }

        let epoch = ExportLoadEpoch(session: "driver", opening: 1)
        let identity = ExportAcceptedIdentity(session: epoch.session, opening: epoch.opening, path: path)
        let receipt = PhotonLoadReceipt(runId: "driver-run", loadGen: .known(1), loadPath: path)
        let adapter = ExportHeadlessAdapter(path: path, width: dims.w, height: dims.h, duration: dims.seconds, capture: { expected in
            ExportLookCapture(mediaPath: path, look: look,
                              raster: PhotonLookRaster(expectedEncode: expected, observedRender: PhotonLookRaster.ObservedRender(width: dims.w, height: dims.h, source: "mpv-video-target-params"), grain: nil),
                              loadReceipt: receipt, producerRunVerified: true, acceptedIdentity: identity, sourceIdentity: nil, exportEpoch: 1)
        }, epoch: epoch)

        // The Start build's own sequence: the recording adapter wraps the adapter (the stash gets the colour probe and the inventory), the preflight plans the job, makeInputs builds the run.
        ExportStartEvidenceStash.shared.recordPlaying(ExportMpvPlayingState(vfJSON: "", cscale: "", osdWidth: dims.w, osdHeight: dims.h), path: path)
        let recording = ExportStartRecordingAdapter(base: adapter)
        let result = ExportAsSeenPreflight.run(adapter: recording, profile: ExportProfile(codec: codec, quality: .crf(18), resolution: .source))
        guard result.job != nil, result.capture != nil else {
            say("RESULT refused preflight: \(result.refusal.map { String(describing: $0) } ?? "no plan and no refusal") | missing: [\(result.missing.joined(separator: "; "))]"); return 3
        }
        guard let inputs = ExportStartAssembly.makeInputs(result: result, adapter: adapter, mpv: ExportMpvLocation(mpvPath: mpvPath, configDir: configDir)) else {
            say("RESULT refused the start inputs were not built (see the start-inputs row in the diag log)"); return 3
        }
        let done = DispatchSemaphore(value: 0)
        var line = "RESULT refused no terminal outcome", code: Int32 = 3
        let legs = ExportControllerLegs(box: ExportRunLeaseBox(), wire: ExportWireObserver(box: ExportRunLeaseBox()), ownerQueue: DispatchQueue(label: "gor.driver.owner"),
                                        enqueueLine: { _, _, _, _, _ in false }, dropRun: { _ in })
        let background = DispatchQueue(label: "gor.driver.start")
        let coordinator = ExportStartCoordinator()
        let decision = coordinator.start(hasPlan: true, prepare: { inputs },
                                         build: { i in
                                             ExportStartOperation.production(background: background, legs: legs, inputs: i, onTerminal: { terminal in
                                                 switch terminal {
                                                 case .finished(.published(let p, let bytes)): line = "RESULT published path=\(p) bytes=\(bytes)"; code = 0
                                                 case .finished(let r): line = "RESULT refused run \(String(describing: r))"
                                                 case .refused(let r): line = "RESULT refused bind \(String(describing: r))"
                                                 case .cancelledBeforeRun: line = "RESULT refused cancelled before the run"
                                                 }
                                                 done.signal()
                                             })
                                         },
                                         onCancelledWhilePreparing: { line = "RESULT refused cancelled while preparing"; done.signal() })
        guard decision == .started else { say("RESULT refused start decision \(decision)"); return 3 }
        if done.wait(timeout: .now() + timeout) == .timedOut { say("RESULT timeout \(Int(timeout)) s"); coordinator.cancel(); return 4 }
        ExportAsSeenAction.logEncoderLog("driver-end")
        say(line)
        return code
    }

    /// The loaded result the detached read fills in: the tuple the driver reports, or nil when any read failed.
    private final class ClipFactsBox: @unchecked Sendable {
        private let lock = NSLock()
        private var value: (w: Int, h: Int, seconds: Double)?
        func set(_ v: (w: Int, h: Int, seconds: Double)?) { lock.lock(); value = v; lock.unlock() }
        func get() -> (w: Int, h: Int, seconds: Double)? { lock.lock(); defer { lock.unlock() }; return value }
    }

    /// Display size and duration of the clip's first video track (the two numbers the playing player reports as media facts).
    /// Every read goes through AVFoundation's supported async loaders (loadTracks(withMediaType:), load(.naturalSize, .preferredTransform),
    /// load(.duration)); no deprecated synchronous accessor is called. The driver calls this from a synchronous entry point, so the load
    /// runs once on a detached task and this call waits for it - the same shape Depth.swift already uses for MLComputePlan.
    static func clipFacts(path: String) -> (w: Int, h: Int, seconds: Double)? {
        let box = ClipFactsBox()
        let done = DispatchSemaphore(value: 0)
        Task.detached(priority: .userInitiated) {
            defer { done.signal() }
            let asset = AVURLAsset(url: URL(fileURLWithPath: path))
            guard let tracks = try? await asset.loadTracks(withMediaType: .video),
                  let track = tracks.first,
                  let geometry = try? await track.load(.naturalSize, .preferredTransform),
                  let duration = try? await asset.load(.duration) else { box.set(nil); return }
            let size = geometry.0.applying(geometry.1)
            let w = Int(abs(size.width).rounded()), h = Int(abs(size.height).rounded())
            let seconds = CMTimeGetSeconds(duration)
            guard w > 0, h > 0, seconds.isFinite, seconds > 0 else { box.set(nil); return }
            box.set((w, h, seconds))
        }
        _ = done.wait(timeout: .now() + 30)
        return box.get()
    }
}
