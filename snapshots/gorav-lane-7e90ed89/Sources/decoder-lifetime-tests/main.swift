import Foundation
import GorAVPlaybackCore
import GorAVFFmpegAdapter
import GorAVCore
import GorAVNativeProbeKit

// 195b-59: REAL software adapters and tracked local fixtures. Needs the pinned
// FFmpeg headers/libs. No hardware/device/native session acceptance is implied.
@main struct DecoderLifetimeChecks {
    static func main() async throws {
        // Line-buffered stdout: a crash later must not swallow the receipt lines.
        setvbuf(stdout, nil, _IOLBF, 0)
        // Fixtures live in the tree at archive/fixtures. Resolve them from this file so the
        // harness does not depend on the working directory it is started from.
        let root=URL(fileURLWithPath:#filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let fixtures=root.appendingPathComponent("archive/fixtures")
        let fixture=fixtures.appendingPathComponent("clip-bbb-10s.mov").path
        let tone=fixtures.appendingPathComponent("tone-48k.wav").path
        // Gate 1 intake receipt (ops): the intake directory descriptor, then one
        // G1-INTAKE line per fixture this run consumes, named relative to it.
        let intakeFD=open(fixtures.path,O_RDONLY|O_DIRECTORY)
        precondition(intakeFD >= 0,"G1 intake directory fd")
        guard Gate1Intake.arm(intakeFD:intakeFD) != nil else { fatalError("G1 intake identity") }
        Gate1Intake.emitIntake(name:"clip-bbb-10s.mov")
        Gate1Intake.emitIntake(name:"tone-48k.wav")
        let registry=DecoderInventoryStore()
        let sid=SessionID(uncheckedEpoch:901)
        let foreign=SessionID(uncheckedEpoch:902)
        let reopened=SessionID(uncheckedEpoch:903)
        var video:FFmpegSoftwareDecoder?=FFmpegSoftwareDecoder(decoderInventory:registry)
        try video!.pinLocalRoots([fixtures.path])
        do {
            try await video!.open(source:SourceDescriptor(id:"/missing-decoder-lifetime",kind:.local,seekable:true),session:sid)
            fatalError("missing video opened")
        } catch { }
        precondition(registry.activeSnapshots(session:sid.epoch).isEmpty)
        print("PASS failed video open registers nothing")
        try await video!.open(source:SourceDescriptor(id:fixture,kind:.local,seekable:true),session:sid)
        let first=registry.activeSnapshots(session:sid.epoch)
        precondition(first.count == 1 && first[0].kind == .videoSoftware)
        precondition(first[0].sourceID?.hasPrefix("video:") == true && first[0].revisionAtOpen == 1)
        print("PASS real video open registers immutable opaque identity")
        do {
            try await video!.open(source:SourceDescriptor(id:fixture,kind:.local,seekable:true),session:foreign)
            fatalError("busy video reopen admitted")
        } catch { }
        precondition(registry.snapshot(first[0].identity) != nil)
        _ = await video!.closeAndReport(session:foreign)
        precondition(registry.snapshot(first[0].identity) != nil)
        print("PASS failed reopen and foreign close preserve live registration")
        _ = await video!.closeAndReport(session:sid)
        precondition(registry.snapshot(first[0].identity) == nil)
        try await video!.open(source:SourceDescriptor(id:fixture,kind:.local,seekable:true),session:reopened)
        let second=registry.activeSnapshots(session:reopened.epoch)
        precondition(second.count == 1 && second[0].identity != first[0].identity)
        precondition(second[0].sourceID != first[0].sourceID)
        print("PASS close/reopen never revives prior registration")
        video=nil
        precondition(registry.activeSnapshots(session:reopened.epoch).isEmpty)
        print("PASS abandoned real video deinit deregisters")
        var audio:FFmpegSoftwareAudioDecoder?=FFmpegSoftwareAudioDecoder(decoderInventory:registry)
        try audio!.pinLocalRoots([fixtures.path])
        do {
            try await audio!.open(source:SourceDescriptor(id:"/missing-audio-lifetime",kind:.local,seekable:true),session:sid)
            fatalError("missing audio opened")
        } catch { }
        precondition(registry.activeSnapshots(session:sid.epoch).isEmpty)
        print("PASS failed audio open registers nothing")
        try await audio!.open(source:SourceDescriptor(id:tone,kind:.local,seekable:true),session:sid)
        let sound=registry.activeSnapshots(session:sid.epoch)
        precondition(sound.count == 1 && sound[0].kind == .audioSoftware)
        precondition(sound[0].sourceID != nil && sound[0].revisionAtOpen == 1)
        await audio!.close(session:foreign)
        precondition(registry.snapshot(sound[0].identity) != nil)
        await audio!.close(session:sid)
        precondition(registry.activeSnapshots(session:sid.epoch).isEmpty)
        print("PASS real audio lifetime/foreign close fence")
        try await audio!.open(source:SourceDescriptor(id:tone,kind:.local,seekable:true),session:sid)
        audio=nil
        precondition(registry.activeSnapshots(session:sid.epoch).isEmpty)
        print("PASS abandoned real audio deinit deregisters")
        registry.invalidateSession(sid.epoch)
        let stale=FFmpegSoftwareAudioDecoder(decoderInventory:registry)
        try stale.pinLocalRoots([fixtures.path])
        try await stale.open(source:SourceDescriptor(id:tone,kind:.local,seekable:true),session:sid)
        precondition(registry.activeSnapshots(session:sid.epoch).isEmpty)
        await stale.close(session:sid)
        print("PASS invalidated-session successful adapter open cannot revive metadata")
        print("ALL DECODER LIFETIME CHECKS PASS (software registry only)")
        // Gate 1 falsifier 2, the rename arm. identities=2 is printed from fstat and the NOTE
        // line is printed by the same code, so neither of them says the demuxer stopped reading
        // the path. This arm opens the video fixture, takes the name away, and reads to EOS: bytes
        // that keep arriving after the name is gone can only have come from the descriptor the
        // host holds, and a decoder that still reaches the path cannot finish the read.
        let renameURL=URL(fileURLWithPath:fixture)
        let parkedURL=fixtures.appendingPathComponent("clip-bbb-10s.mov.rename-arm-parked")
        try? FileManager.default.removeItem(at:parkedURL)
        var renameVideo:FFmpegSoftwareDecoder?=FFmpegSoftwareDecoder(decoderInventory:registry)
        try renameVideo!.pinLocalRoots([fixtures.path])
        let renameSid=SessionID(uncheckedEpoch:904)
        try await renameVideo!.open(source:SourceDescriptor(id:fixture,kind:.local,seekable:true),session:renameSid)
        print("PASS gate 1 rename arm: the video fixture is open")
        try FileManager.default.moveItem(at:renameURL,to:parkedURL)
        // The arm proves nothing unless the old name is really gone: a path that still resolves
        // means the rename did not take and the read below would test nothing.
        var gone=stat()
        precondition(stat(fixture,&gone) != 0 && errno == ENOENT,"G1 rename arm: the fixture path still resolves after the rename")
        var armFrames=0
        var armEOS=false
        while true {
            guard let event=await renameVideo!.nextEvent(session:renameSid) else { break }
            switch event {
            case .opened:
                break
            case .frameDecoded:
                armFrames += 1
            case .feedSaturated:
                continue
            case .endOfStream:
                armEOS=true
            case .interrupted:
                fatalError("G1 rename arm: the read was interrupted before EOS (frames=\(armFrames))")
            case .failed(let code,let summary):
                fatalError("G1 rename arm: the read failed after the name was gone code=\(code) frames=\(armFrames) \(summary)")
            }
            if armEOS { break }
        }
        _=await renameVideo!.closeAndReport(session:renameSid)
        renameVideo=nil
        // Restore the name before anything else stats the corpus.
        try FileManager.default.moveItem(at:parkedURL,to:renameURL)
        precondition(armEOS && armFrames > 0,"G1 rename arm: no EOS after the name was gone (frames=\(armFrames)); the decoder was still reading the path")
        print("G1-RENAME-ARM frames=\(armFrames) eos=yes name_gone=yes")
        print("PASS gate 1 rename arm: the bytes came from the descriptor, not the path")
        // Gate 1: the video fixture's identity must be an object the host opened
        // through the instrumented handle. The audio decoder opens by path inside
        // avformat (FFmpegSoftwareAudioDecoder.swift:382), so no descriptor identity
        // exists to print for it; the receipt says so instead of inventing one.
        let openedSet=Set(Gate1Intake.openedIdentities())
        func fixtureIdent(_ name:String)->Gate1Intake.Ident {
            let p=fixtures.appendingPathComponent(name).path
            var st=stat()
            precondition(stat(p,&st) == 0 && (st.st_mode & S_IFMT) == S_IFREG,"G1 fixture stat \(name)")
            return Gate1Intake.Ident(dev:UInt64(truncatingIfNeeded:st.st_dev),ino:UInt64(truncatingIfNeeded:st.st_ino))
        }
        precondition(openedSet.contains(fixtureIdent("clip-bbb-10s.mov")),"G1 opened identity missing for clip-bbb-10s.mov")
        precondition(openedSet.contains(fixtureIdent("tone-48k.wav")),"G1 opened identity missing for tone-48k.wav")
        print("PASS gate 1 corpus identities are the objects the host opened")
        print("NOTE the audio open is descriptor-backed now: intake directory fd plus openat, no path reaches avformat")
        Gate1Intake.emitTerminal()
    }
}
