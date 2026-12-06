// W-gdb-036 sidecar fixture rows for cue-output-tests.
// Replays kits/sidecar-fixtures/expected/*.json against the pinned product
// surface (product pin 2112af0d60df16c5473173b664903f76ce54173e):
//   SubtitleAutoLoad.discover(forVideoPath:) -> [Candidate]
//   SubtitleSidecarSession replaceSource / loadExactPrimary / select
// Row statuses in the tables: "pinned" asserts packet-pinned behaviour;
// "assumed"/"derived" rows are reported with their status tag so a
// divergence from the prose-pinned behaviour is visible in the output.
import Foundation
import GorAVSubtitles
import GorAVPlaybackCore

