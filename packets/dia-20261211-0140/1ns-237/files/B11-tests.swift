// 1ns-237 B11 (CONF-global-sub-file-paths) tests. Fragment: append to the
// GorAVSubtitles test target. Counting runner assumed: check(_:_:) increments
// a passed counter and logs failures. 10 top-level check statements, none in a
// loop, so the run must print ALL_CHECKS_PASS n=10.

let videoPath = "/media/films/movie.mkv"
let videoDir = "/media/films"

// S1 no configured search paths: the video's own directory, nothing else
check(SubtitleAutoLoad.searchDirectories(forVideoPath: videoPath, searchPaths: []) == .success([videoDir]), "S1 empty list is the video directory only")

// S2 the configured order is the returned order
check(SubtitleAutoLoad.searchDirectories(forVideoPath: videoPath, searchPaths: ["sub", "Subs"]) == .success([videoDir, videoDir + "/sub", videoDir + "/Subs"]), "S2 configured order preserved")

// S3 a repeated entry collapses to its first occurrence
check(SubtitleAutoLoad.searchDirectories(forVideoPath: videoPath, searchPaths: ["sub", "sub"]) == .success([videoDir, videoDir + "/sub"]), "S3 duplicate entry collapses")

// S4 an absolute entry is a typed refusal, never a silent skip
check(SubtitleAutoLoad.searchDirectories(forVideoPath: videoPath, searchPaths: ["/abs"]) == .failure(.notADirectoryName("/abs")), "S4 absolute entry refused by name")

// S5 a parent traversal is refused
check(SubtitleAutoLoad.searchDirectories(forVideoPath: videoPath, searchPaths: ["../x"]) == .failure(.notADirectoryName("../x")), "S5 traversal refused")

// S6 a separator makes the entry a path, not a directory name
check(SubtitleAutoLoad.searchDirectories(forVideoPath: videoPath, searchPaths: ["a/b"]) == .failure(.notADirectoryName("a/b")), "S6 separator refused")

// S7 an empty entry is refused
check(SubtitleAutoLoad.searchDirectories(forVideoPath: videoPath, searchPaths: [""]) == .failure(.notADirectoryName("")), "S7 empty entry refused")

// S8 candidates follow directory order, and exact-basename before tagged inside one directory
let listings = [videoDir: ["movie.srt", "movie.en.srt"], videoDir + "/sub": ["movie.srt"]]
check(SubtitleAutoLoad.discover(forVideoPath: videoPath, searchPaths: ["sub"], entriesByDirectory: listings).map { $0.map(\.path) } == .success([videoDir + "/movie.srt", videoDir + "/movie.en.srt", videoDir + "/sub/movie.srt"]), "S8 directory order then exact before tagged")

// S9 a configured directory with no listing contributes nothing and is not an error
check(SubtitleAutoLoad.discover(forVideoPath: videoPath, searchPaths: ["absent"], entriesByDirectory: [videoDir: ["movie.srt"]]).map { $0.map(\.path) } == .success([videoDir + "/movie.srt"]), "S9 absent directory is not an error")

// S10 no sidecar anywhere is an empty result, never a refusal
check(SubtitleAutoLoad.discover(forVideoPath: videoPath, searchPaths: ["sub"], entriesByDirectory: [videoDir: ["movie.mkv", "notes.txt"]]).map { $0.count } == .success(0), "S10 no sidecars is a fact, not an error")
