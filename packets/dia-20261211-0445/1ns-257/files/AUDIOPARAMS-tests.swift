// 1ns-257 (PROP-audio-params) tests. Fragment: append to the GorAVPlaybackCore test
// target. Counting runner assumed. 7 top-level check statements, no loop, so the run
// must print ALL_CHECKS_PASS n=7.

// S1 a plain stereo float stream is carried as reported
check(audioOutputParams(format: "fltp", sampleRate: 48000, channelCount: 2, channelLayout: "stereo") == .success(AudioOutputParams(format: "fltp", sampleRate: 48000, channelCount: 2, channelLayout: "stereo")), "S1 fltp 48k stereo carried")

// S2 an empty format is refused, not carried as ""
check(audioOutputParams(format: "", sampleRate: 48000, channelCount: 2, channelLayout: "stereo") == .failure(.emptyFormat), "S2 empty format refused")

// S3 a zero sample rate is refused by field name
check(audioOutputParams(format: "fltp", sampleRate: 0, channelCount: 2, channelLayout: "stereo") == .failure(.nonPositiveSampleRate(value: 0)), "S3 zero sample rate refused")

// S4 a negative channel count is refused by field name
check(audioOutputParams(format: "fltp", sampleRate: 48000, channelCount: -1, channelLayout: "stereo") == .failure(.nonPositiveChannelCount(value: -1)), "S4 negative channel count refused")

// S5 six channels are carried as six, never forced to stereo
check(audioOutputParams(format: "fltp", sampleRate: 48000, channelCount: 6, channelLayout: "5.1").map(\.channelCount) == .success(6), "S5 six channels carried as six")

// S6 an empty layout is carried as empty, not invented from the channel count
check(audioOutputParams(format: "fltp", sampleRate: 48000, channelCount: 2, channelLayout: "").map(\.channelLayout) == .success(""), "S6 empty layout carried, not invented")

// S7 one channel is not stereo
check(audioOutputParams(format: "s16", sampleRate: 44100, channelCount: 1, channelLayout: "mono").map(\.isStereo) == .success(false), "S7 one channel is not stereo")
