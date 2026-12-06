// VT-PRODUCER: independently authored from the public FFmpeg hwcontext,
// codec get_format and VideoToolbox frame layout documentation. Sources
// are recorded in docs/diagnostics/VT-PUBLIC-PRODUCER.md. No decoder close
// implementation is used here. Call all instance methods on decoder owner.
import Foundation
import CFFmpeg
import GorAVPlaybackCore
