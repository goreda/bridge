# implement-a-subtitle-whose-size-cannot-be-read-is-refused - desk read of the 1ns return

Card pin: d488bb479ef7dc30f59406c31507aa81797efc32. Return: 2026-12-24, state returned-unlanded.
Artifacts in this directory:
  CHANGE-0612-SubtitleTrack.patch            1,534 B  sha256 bac9f9ef73ae489ef14f782d98d53dc5b46a279c0aabfbdf60ffb3189121cf91
  UNTRUSTED-lab-harness-do-not-execute.sh    8,735 B  sha256 0d38537b37d698640c806afc91326099a05fecad7b031bbeb0989694b36b0024

## What the patch does, read not run

One hunk, one function: SubtitleTrack.load(path:). The size check that used to run only when the file's attributes
could be read becomes a guard that requires a readable size:

    guard let attributes = try? FileManager.default.attributesOfItem(atPath: path),
          let sizeNumber = attributes[.size] as? NSNumber,
          let size = Int(exactly: sizeNumber), size >= 0 else {
        throw LoadError.unreadable(path: path)
    }
    if size > limits.maxBytes { throw LoadError.oversized(...) }

## Against the five acceptance items

1. size cannot be read -> refused before content is read, with LoadError.unreadable: YES, by reading. The guard runs
   before contents(atPath:).
2. a file under the limit still loads: YES, the guard passes and the read path is untouched.
3. a file over the limit is still refused for its size: YES, LoadError.oversized is kept with the same arguments.
4. a source that does not exist is still refused as unreadable: YES, attributesOfItem throws, the guard fails, and the
   refusal is .unreadable - the same outcome the old code reached through contents(atPath:) returning nil.
5. a test red without the change and green with it: the lab reports base 13 pass / 3 fail and patch 16 pass / 0 fail
   on Swift 6.2.3 Linux with parser doubles. NOT reproduced here: the harness is untrusted and was not run, and the
   owner's order forbids compiling on his machine.

## Outside the size path

Nothing else in the file changes and no other call site is touched. One nuance worth naming: a size that does not fit
in Int, or a negative one, now refuses as unreadable where the old code skipped the size check and read the file. That
is inside the card's intent - a size that cannot be trusted is a size that cannot be read - and it cannot be reached
from a real file's attributes.

## Verdict

Applies cleanly to goreda/gorav HEAD e7ecb2c9 (git apply --check, read-only). Landable on the reading, with the fifth
item resting on the lab's harness alone. Not landed, not compiled, and it stays returned-unlanded until the product
side runs it.
