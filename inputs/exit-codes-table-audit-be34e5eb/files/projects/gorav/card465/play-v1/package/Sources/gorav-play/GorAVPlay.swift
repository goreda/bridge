#if canImport(AppKit) && canImport(CoreAudio)
import AppKit
import Foundation
import GorAVMacShell

// gorav-play: real-clip playback entry point (card 465, 2026-10-25).
// Plays ONE bundled muxed A/V clip (mov: mpeg4 video + pcm_s16le audio)
// through the real GorAVMacShellApp path: FFmpeg software decode ->
// NSWindow display sink + AudioUnit default-output sink, never NullSink.
// Explicit NSApp.run() runloop on the main thread; async playback on a Task
// (same shape as gorav-sink-check; no top-level statements in either branch).
// Native compilation and runtime were not performed before authoring:
// any compile error here is reported by the kit into the result file.
@main
struct GorAVPlayMain {
    static func main() {
        let args = CommandLine.arguments
        guard args.count >= 2 else {
            FileHandle.standardError.write(Data("usage: gorav-play <avPath> [holdSeconds]\n".utf8))
            Foundation.exit(2)
        }
        let clip = args[1]
        let hold: Double = (args.count >= 3 ? Double(args[2]) : nil) ?? 4.0
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        app.activate(ignoringOtherApps: true)
        Task { @MainActor in
            do {
                try await GorAVMacShellApp.runMuxed(path: clip)
            } catch {
                FileHandle.standardError.write(Data("GORAV_PLAY_ERROR: \(error)\n".utf8))
                Foundation.exit(1)
            }
            // AppKit isVisible and positive windowNumber during uploads only.
            // No system window-list lookup or pixel capture is performed.
            let onScreen = KitDisplayTelemetry.visibleUploads > 0
            print("gorav play: windowOnScreen=\(onScreen ? 1 : 0)")
            print("gorav play telemetry: displayUploaded=\(KitDisplayTelemetry.uploads) displayNoPixel=\(KitDisplayTelemetry.noPixels) audioCallbackRealBytes=\(KitAudioTelemetry.consumed)")
            if hold > 0 {
                print("gorav play: playback finished, holding window \(Int(hold))s")
                try? await Task.sleep(nanoseconds: UInt64(hold * 1_000_000_000))
            }
            Foundation.exit(0)
        }
        app.run()
    }
}
#else
import Foundation
@main
struct GorAVPlayUnsupportedMain {
    static func main() {
        print("gorav-play: real display/audio sinks require macOS (AppKit/CoreAudio); unsupported on this host")
        Foundation.exit(3)
    }
}
#endif
