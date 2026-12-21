public struct SubtitleCue: Equatable {
    public let index: Int
    public let startSeconds: Double
    public let endSeconds: Double
    public let lines: [String]
    public init(index: Int, startSeconds: Double, endSeconds: Double, lines: [String]) {
        self.index = index; self.startSeconds = startSeconds; self.endSeconds = endSeconds; self.lines = lines
    }
}
