# 1ns-B08 LAUNCH-sub-visibility (BACKLOG-1NS rank 8, pulled 2026-12-10 21:15 UTC)

waiting on: controller test target file (gorav main tip; not bridge-readable), since 2026-12-10 21:09 UTC

Files:
- SubtitleController.swift (whole changed file; base is the 1ns-204
  packet's export, unchained from the B01-B05 typography chain)
- base-SubtitleController.swift (packet export, for the diff)
- BASE-SHA256.txt
- B08-tests.swift (test block for the controller target's main-tip test
  file, not bridge-readable; same REQUEST file prerequisite as 1ns-223)
- gor-callsite-B08.diff.txt (proposed gor call-site diff, NOT_RUN on macOS)

Change (pure): LaunchSubVisibility, a typed launch value: visible (Bool),
hudReason (String, caller-supplied, carried on the value; this module never
invents one), and mpvArgument rendered FROM the value, so the yes/no
literal can never drift apart from the decision or its reason. V1 pins that
visible:false renders exactly "--sub-visibility=no", the literal it
replaces, so the change is behavior-preserving at the argument list.

LEDGER evidence line: LAUNCH-sub-visibility | mpv launch option
--sub-visibility=no | gor AppDelegate.swift (snapshots/LATEST/gorav/docs/
LEDGER.tsv:61). DRIFT NOTE: LEDGER cites AppDelegate.swift:1260; in the
LATEST snapshot the literal sits at Sources/gor/App/AppDelegate.swift:1485
(path and line both drifted from the LEDGER citation).

gor call-site diff: proposed in gor-callsite-B08.diff.txt, NOT_RUN on
macOS. The HUD reason string in the diff is a PLACEHOLDER for the desk: the
actual reason text is gor product copy, not bridge-decidable.

EXECUTED here: construction. NOT_RUN: controller target run and the macOS
gor build; prerequisite: Linux Swift 6.0.3 plus the main-tip controller
test file for the module side, and a macOS host for the gor call site;
goreda or in2 runs it.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)'
SubtitleController.swift B08-tests.swift` -> exit 1 (no matches; clean).
No private tree paths. Not pushed.
