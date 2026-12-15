# 1ns-322 return: the RUN5 shape in words, and the Linux run

Words only: no paths, no line numbers, no sizes, no hashes, per the scrubbed card.

## 1. What the machine takes in and what it emits

The machine speaks in phases: idle, seeking, gating, re-armed landing, awaiting audio landing, landed, muted, failed.

It takes plain values, not callbacks, each tied to a seek generation:

- a frame-0 gate poll: whether the gate is still pending, how many frames were shown, how many were dropped before a
  landing, how many pulls were stale, how many shows were fenced, how many other drops, and which refusal tokens appeared;
- a teardown observation: whether the gate was torn down, and whether it was cancelled;
- the audio leg's outcome: refused, or ready;
- an explicit audio-state witness: unmuted;
- a begin-seek for a target position, a cancel request, a ring-reset-done, and an anchored producer resume;
- a tick carrying elapsed time in the strict whole-seconds-plus-attoseconds form, with a coarser seconds-only wrapper.

It emits typed effects: seek committed; fail seek with a reason token, one of which is the landing timeout; report audio
state as unmuted; close the audio leg as a typed mute with a reason, which is the only mute the machine can produce;
reset the ring for the seek, which itself carries the provider seek and the anchored producer resume; and a pure read of
that same post-commit audio chain.

Two rules carry the shape. A new generation may begin from every phase, and late events from an older generation are
dropped by their tag. The landing deadline is strictly past the gate window, and when it passes the machine fails with
the timeout token and reports the audio state as unmuted, so no wait is endless and no mute is implied.

## 2. The RUN5 shape, in those terms

What the gate reported: torn down true, cancelled false, three times in a row. The counters said frames had entered the
pipeline (uploads and submits present, no missing identifiers, no refusals) and that nothing had been shown yet.

How the venue classified it: the empty answer from the gate was read as a timeout, and because the audio leg had been
closed by then, the venue's line recorded one failure that joined two separate facts, no presentable frame yet and audio
already muted. One token carried both.

How the shell forwards it: the shell reports the poll values and the teardown flags unchanged, tagged with the current
generation, and does not decide anything. The audio leg's outcome is forwarded as refused or ready. The ordering after a
commit belongs to the machine, not the shell: the ring reset the machine emits is what carries the provider seek and the
anchored resume.

What the machine takes in and emits for this shape: it takes the teardown-empty poll inside the current generation, it
emits a re-arm with no mute and no failure, and on the first accepted present it lands. It does not emit the timeout
token here and never a mute on this path.

The defect this names, in one sentence: a teardown empty answer with presentable frames in flight is not a timeout. The
machine's behaviour is the corrected reading; the RUN5 line is evidence of the old reading, not of the machine.

## 3. The Linux run

NOT_RUN, and plainly so. This seat has no Swift toolchain: no swift and no swiftc on either host I hold, and no Swift
install root to point at. I did not substitute another type, another runner or a re-implementation, so there are no
emitted effects, no pass or fail count and no exit status to report. Any number here would be invented.

What is missing, named rather than implied: a Linux Swift toolchain of the version the project's own full-package builds
used, plus a checkout at the pin. The pinned type is Foundation only and the module's test targets have built and run on
Linux before, so the run is possible on a host that has that toolchain; it is not possible on this one.

Whoever holds such a host can run it without further instruction from me: build the module at the pin, drive the pinned
type through the RUN5 shape described above (teardown empty answer with presentable frames in flight, inside one
generation, then the tick that used to time out), assert the emitted effects rather than a log line, and report the
pass count, the fail count and the exit status.
