// EmbeddedCueSession.swift. Session side for embedded
// subtitle packets: owns one EmbeddedCueDecoder per subtitle stream, the stream
// selection and the counters, and turns a packet tapped at the demux drop (
// subtitlePacketSink) into .appeared events for SubtitleSidecarSession.routeEmbedded.
