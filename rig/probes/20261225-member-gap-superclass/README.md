# A member gap on a tree type: whose defect is it?

Measured 2026-12-25 on gor-stubs-20261225a (sha1 eeb8bbc68eb0), Swift 6.0.3 Linux.

The five-file delivery manifest at `05f37acd05` reported five `real` diagnostics in `Playback/Gates.swift`,
three of them `value of type 'GorAVPlayerHost' has no member 'window'`. `GorAVPlayerHost` is the tree's own
class (`Gorav.swift:20`, `final class GorAVPlayerHost: NSWindowController`) and this stub set never declares
`NSWindowController`, so `window` is a member it inherits from a class the run cannot see. The classifier's
MEMBER_GAP rule keyed on the receiver being a stub type or Apple-prefixed, so a tree subclass fell to
`product` and three instrument gaps were billed as the tree's.

## The two fixtures

`probe-absent-superclass.swift` - a tree class whose superclass the set does not declare, member access.
`probe-root-class.swift` - the same diagnostic shape with nothing to inherit, so the tree's own.

Run from a fixture tree whose app directory is `src/app`; the lines below are that run's output, unchanged:

    perfile: stub-gap /tmp/fix2work/prepend-src/probe-absent-superclass.swift:7:44 symbol=ProbeHost.window stub=absent-superclass(NSWindowController)
    perfile: RED /tmp/fix2/src/app/probe-root-class.swift errors=1 first=value of type 'ProbeRoot' has no member 'window'
    perfile: NOT-REAL /tmp/fix2/src/app/probe-absent-superclass.swift diagnostics=2 real=0 (stub-gaps=1 platform=0 cascade=0 context=0 unresolved=1 objc=0) - every diagnostic here belongs to another class, so this file is neither clean nor red
    perfile: files=2 population=2 clean=0 red=1 diagnostics-not-real=1 objc-files=0 objc-sites=0 cascade=0 (of them ambiguity-after-platform=0) platform=0 platform-files=0 errors=3 accepted=0 owners[real=1 platform=0 objc=0 cascade=0] stub-gaps=1 context=0 unresolved=1 first=value of type 'ProbeRoot' has no member 'window'

The pair is the rule: the first is a stub gap because the run cannot see an inherited member, the second is a
product error because a root class inherits nothing. A rule that answered both the same way would either excuse
real defects or bill the set's thinness to the tree.

## The command

    python3 rig/perfile --tree <fixture tree> --app <fixture tree>/src/app \
      --stubs rig/swift-check/stubs-20261225a --stub-modules <work>/stubmod --modules <work>/appmod \
      --work <work> --tree-sha fixture --stub-set gor-stubs-20261225a --manifest <two files> \
      --prepend-import Darwin --prepend-import FoundationNetworking --names

## The same rule on the delivery tree

    perfile: stub-gap .../Playback/Gates.swift:130:40 symbol=GorAVPlayerHost.window stub=absent-superclass(NSWindowController)
    perfile: stub-gap .../Playback/Gates.swift:212:30 symbol=GorAVPlayerHost.window stub=absent-superclass(NSWindowController)
    perfile: stub-gap .../Playback/Gates.swift:325:37 symbol=GorAVPlayerHost.window stub=absent-superclass(NSWindowController)

`owners[real]` 11 -> 8 and `stub-gaps` 45 -> 48 on the same tree, the same set and the same run; `errors=129`
unchanged, because the three diagnostics changed class and did not disappear. `Gates.swift` stays red on its
remaining two, `cannot convert value of type 'Duration' to expected argument type 'Int32'` at :357:42 and
:357:50 - those are NOT classified by this rule and are still to be measured.

The trigger is still in place: this set does not declare `NSWindowController`, so the three lines stay stub gaps
until that type is added as its own single addition to the set's VERSION.md.
