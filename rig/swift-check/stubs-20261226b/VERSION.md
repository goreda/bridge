# gor-stubs-20261226b

This set is `gor-stubs-20261226a` plus one module: **CoreFoundation**. Nothing else changed, and the
older name is not edited in place, because a set that changed is a new identity and a run's provenance
line has to name the set it measured (main, 2026-12-25).

## Why CoreFoundation, in the compiler's words

On the other seat's box, with `stubs-20261226a` and the instrument at perfile sha1 `19447bc3`:

    apptarget: stub set failed to build: AVKit, Accelerate, AppKit, Cocoa, CommonCrypto, CoreText, MetalKit, PDFKit
    AppKit/AppKit.swift:14:19: error: no such module 'CoreGraphics'

The first error is not the cause. `AppKit.swift:13` is `@_exported import CoreFoundation`, and the set had
no CoreFoundation module at all: eleven of its files import it (AVFoundation, AppKit, ApplicationServices,
AudioUnit, CoreGraphics, CoreMedia, CoreText, CoreVideo, ImageIO, Metal, QuartzCore), so the module every
one of them stands on was missing. `stubs-20261225a` never hit it because none of its files imported
CoreFoundation.

## What is declared here, and what established it

Only what the set's own files require, each group named in the file itself: the scalar aliases
(`CFIndex`, `CFTimeInterval`, `CFTypeID`, `CFStringEncoding`), the reference aliases (`CFStringRef`,
`CFDictionaryRef`, `CFArrayRef`, `CFURLRef`, `CFDataRef`, `CFAllocatorRef`), `CFRange`, a `CFString` class
with `CFStringCreateWithCString`, the boxed types (`CFDictionary`, `CFArray`, `CFURL`, `CFData`,
`CFAllocator`, `CFError`), `CFRunLoopSource`, and `CFRunLoopMode` as a typealias of `CFString` — because
AppKit.swift:1287-1290 returns a `CFString` from `CFRunLoopMode.commonModes`, which only typechecks if the
two are the same type. That line, not a guess, is what fixed the shape.

## What it does not do

It does not model CoreFoundation behaviour, and it is not a widening pass: no declaration was added to
silence a diagnostic that did not name it. Product files that reach CF types they do not use yet will
still report a stub gap, and that is the set working.

## Earlier: gor-stubs-20261225a

The set today's gate runs is `gor-stubs-20261222e`. This directory is the next set, derived one diagnostic at a
time from the typecheck's own errors rather than from a wish list, and it exists so that each addition carries
the diagnostic that asked for it.

## Additions, in the order they arrived

| # | symbol | module | brought by | effect |
|---|---|---|---|---|
| 1 | `autoreleasepool(invoking:)` | ObjectiveC | `TorrentSession.swift:58:36: error: cannot find 'autoreleasepool' in scope` | that file: 1 diagnostic -> 0 |
| 2 | `NSWindow.ignoresMouseEvents`, `NSWindow.alphaValue` as settable stored properties (they were get-only computed in an extension) | AppKit | `Torrent.swift:750:14` and three more: `cannot assign to property: 'ignoresMouseEvents' is a get-only property` | Torrent.swift: 92 diagnostics -> 85, real 11 -> 5 |
| 3 | `NSString.DrawingOptions` with `usesLineFragmentOrigin` and `usesFontLeading`, and `NSAttributedString.boundingRect(with:options:)` | AppKit | `Torrent.swift:1000:28: reference to member 'usesLineFragmentOrigin' cannot be resolved without a contextual type` (and `:1000:53` for the second) | same run as 2 |
| 4 | `NSWindowController` as a class: `init(window: NSWindow?)` and a settable `window: NSWindow?` | AppKit | `Gates.swift:130:40`, `:212:30`, `:325:37`: `value of type 'GorAVPlayerHost' has no member 'window'`, and, with that file as the primary file, `Gorav.swift:243:9: error: 'super' members cannot be referenced in a root class` on `super.init(window: nil)` | `errors` 129 -> 127 and `stub-gaps` 48 -> 46: the three `GorAVPlayerHost.window` lines leave and one new gap appears in their place (`NSScreen.colorSpace`, Gates.swift:213:143, which the resolved `window?.screen` exposes); `real` stays 8 because those three were already stub gaps |

Evidence for 4: the receiver is the app target's own subclass (`final class GorAVPlayerHost: NSWindowController`),
so the missing member is inherited, and the compiler's own root-class message names the cause: the superclass was
not declared. The set now declares it; nothing was removed from the tree.

`autoreleasepool` is an Apple API, not a declared gap: on a Mac it comes from the ObjectiveC module, and this rig
carries an ObjectiveC module, so a `#if canImport(ObjectiveC)` branch in the tree is live here. Without the
function every such branch reports a gap in the stub as if it were a defect in the tree.

Signature, from the platform:

    public func autoreleasepool<Result>(invoking body: () throws -> Result) rethrows -> Result

## What this set is not

It is not a superset of `stubs-e` and not a replacement for it: it is a copy of `stubs-e` with the additions
above, kept as its own directory so a run's provenance line names the set it measured. Nothing was removed.

Evidence for 2: the product assigns to both properties. A property the product assigns to cannot be modelled
read-only; a get-only stub turns a correct tree into a diagnostic. That is the rule for this class, and it is
the product's own assignment, not a guess about AppKit.

Evidence for 3: the product passes both members at Torrent.swift:1000. Linux Foundation has neither the type nor
the members, so the member lookup had no contextual type.

## Next inputs, measured, not yet added

- `Torrent.swift:2854:34: cannot convert value of type '__socket_type' to expected argument type 'Int32'` and
  `:2862:84` the assignment form, plus three "type of expression is ambiguous" lines at :2894, :2896, :2899.
  All five are the same surface: Linux's `SOCK_DGRAM` is an enum (`__socket_type`) where Darwin's is an `Int32`.
  The tree compiles on a Mac; this is a platform difference, and it belongs in the platform class rather than in
  the stub. Not added here.

The `documentView` class (18 lines at `:270` and around) was withdrawn as a stub input: it was my own missing
`--prepend-import FoundationNetworking`, and with that flag the lines do not appear at all.
