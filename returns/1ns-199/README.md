# 1ns-199 standalone harness for NodeSourcePreparation (lab 1ns)
Tree: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (d323efd5).
Product: Sources/GorAVPlaybackCore/NodeSourcePreparation.swift (149 lines).
Grep of the d323efd5 tree: no test target references these types; the
card's statement holds. No caller exists in the public Sources tree.
Imports: Foundation + GorAVCore (+ Glibc on Linux); the process path is
Linux-only by design (#if os(Linux), :40-61) and the desk runs Linux.
Files: main.swift (22 checks), Package.diff (executable target
lab-node-source-tests after seek-pacing-tests, Package.swift:140; test
wiring, judgment call). URLs, filenames and the fake resolver script are
invented lab data; nothing touches the network. NOT_RUN; in2 desk run.
Checks read these product file:lines:
- N1 unsupported route (:37). N2-N6 selection_required: missing, empty,
  slash, dotdot, control character (:34).
- N7-N10 invalid_config: relative node/script, timeout 0 and 301 (:39).
- N11 cancelled before spawn (:66). N12 spawn_failed (:92).
- N13 bad_result (/bin/true: empty stdout fails the JSON/field guards,
  :51-54). N14 source_refused (/bin/false exit status, :143-145).
- N15 timeout (invented sleep script, SIGTERM/SIGKILL teardown,
  :104-107, :141). N16 stdout_limit (invented noisy script, :113-120).
- N17-N18 success path with an invented local resolver script: prepared
  fields and file on disk (:41-58). N19-N20 PreparedLocalMedia.release
  removes the directory and is idempotent (:14-21).
- N21-N22 the mega route needs no selection and ignores one (:34-36).
Route shapes are pinned from GorAVCore/OpenURLRouter.swift (:64-131):
https://transfer.it/t/<token> -> needsTransferResolver, mega.nz /file/
-> needsMegaResolver, any other admitted https URL -> unsupported_route.
Every check is derived from the source, not a run; all NOT_RUN.
