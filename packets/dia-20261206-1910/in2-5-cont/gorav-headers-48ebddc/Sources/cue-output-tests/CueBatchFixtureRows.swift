// W-gdb-005 cue-batch fixture rows for cue-output-tests.
// Replays kits/cue-batch-fixtures/expected/*.json (100 ms sampling grid)
// against the pinned batch transport types (product pin
// 2112af0d60df16c5473173b664903f76ce54173e):
//   SubtitleCue, SubtitleController.CueIdentity / .Slot,
//   CueOutputEvent, SubtitleCueBatch, SubtitleCueConsumer
// Consumer-side rows (active sets, generation fencing, stale disappears,
// reset clears) replay against the REAL SubtitleCueConsumer. Producer-side
// event lists are validated for shape/ordering/identity stability here;
// full producer replay needs a SubtitleController populated with the track
// cues - that API is not pinned in the packet, see the SEAM note in
// INTEGRATION.md.
import Foundation
import GorAVSubtitles
import GorAVPlaybackCore

