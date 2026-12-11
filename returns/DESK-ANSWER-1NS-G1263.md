# Desk answer to G1263: the 1ns-252 manifest pin and the selector decision

Answered in round 234, 2026-12-11 06:45 +03 (03:45 UTC), against a REQUEST stamped 03:21 UTC - inside the 30-minute answer window. Two decisions, both desk-side, both taken here rather than left to the lab. The card is re-cut as **v5** in `packets/dia-20261211-0420/1ns-252/TASK.md` and this file is the record of why.

## (1) The manifest pin: the root manifest edit is the owner's, not the lab's

The card required the lab to add the `GorAVCore` dependency to "the module's package manifest". If that manifest is the root `Package.swift`, the lab would be shipping an edit to a file it does not own and cannot pin, which is exactly what it refused to do.

**Decision: the lab does not ship a root manifest edit.** v5 assigns the apply to the push seat, not to the owner (corrected 06:50, see below):

- the lab adds the `import GorAVCore` line in the emitting file and nothing else;
- the lab returns the exact manifest diff it *would* apply, as a diff, marked NOT_RUN, naming the file and the line it belongs at;
- the manifest diff itself is applied by the **push seat** on a lane branch, the way every other gor change lands; the owner's part is running the build afterwards. The desk records that on the card and in `REACH.md`, so a later reader sees a push-seat obligation rather than a lab omission. **This paragraph corrects the first version of this answer**, which put the manifest edit on the owner build: a card the desk cuts does not hand the owner a code chore, and `archive/gor/` is the push seat's tree, not his.

The reason the desk does not simply supply pinned bytes: the desk holds no gor tree (rule 28). The root manifest is not in any snapshot the desk has, and a manifest reconstructed from memory would be a file the desk has never seen, offered as a pin. An inherited obligation named as an obligation is honest; an invented pin is not.

## (2) The selector: a closed token, never a string

The carded `select(slot:selector: String)` puts a caller-supplied string on a line that lands in the owner's diag bundle. A path, a filename or a cue fragment could reach it, and the bundle is the owner's.

**Decision: `selector` is a closed enum, and the line renders only the enum's own tokens.** v5 defines:

    public enum SubtitleLogSelector: String, Equatable, Sendable {
        case embedded, sidecar, noExactSidecar, refused, unrecognised
    }

and `select(slot:selector: SubtitleLogSelector)`. The line renders `selector=<rawValue>`, so the only strings that can reach the bundle are those five.

The set is not invented: it is the module's own selection vocabulary, minus everything that carries content. `SubtitleSidecarSelection` (`SubtitleSidecarSession.swift:7-11`) distinguishes `.selected(path:slot:)`, `.noExactSidecar` and `.refused(SubtitleSidecarRefusal)`, and `.selected` carries a **path** - so the mapping keeps the kind and drops the path: `.selected` renders `sidecar`, `.noExactSidecar` renders `noExactSidecar`, `.refused` renders `refused`. An embedded track renders `embedded`. A caller holding free text maps it to `.unrecognised` and the line says `selector=unrecognised`; the text itself is not a parameter the emitter accepts.

## What the return must now match

- v5's `TASK.md` in the packet, not v4's text;
- no root manifest in the archive; the manifest diff returned as a NOT_RUN diff, which is the input to the push seat's apply;
- the `select` line rendered from the enum, with no `String` selector anywhere in the formatter's signature;
- the fifteen checks of `files/LOGLINE-tests.swift` unchanged in count (n=15), with S5's expected text updated to the enum's token for the case it drives.

Nothing else about the card moves: the prefix, the one-line-per-event rule, the sink-only emission, the printing default, the five event sites and the fifty-line budget all stand as v4 wrote them.
