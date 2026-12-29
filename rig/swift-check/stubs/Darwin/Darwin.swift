// Darwin: the C library module macOS imports by that name. On Linux the same
// surface is Glibc, so this module is that re-export and nothing invented.
// Anything Darwin-only that the tree uses (mach, os_log, ...) stays a gap.
@_exported import Glibc

// Established by: the macOS SDK, where RUSAGE_SELF is an Int32 constant and
// getrusage(_ who: Int32, _ usage: UnsafeMutablePointer<rusage>?) -> Int32. On Linux the same call takes
// __rusage_who_t while the constant is typed __rusage_who, so a caller that passes the constant to the
// function does not compile here although it does on the owner's Mac. Declaring the Darwin shape is
// what makes the rig measure the Darwin call site.
public let RUSAGE_SELF: Int32 = 0
public func getrusage(_ who: Int32, _ usage: UnsafeMutablePointer<rusage>?) -> Int32 { 0 }

// Apple Darwin: thread_t is a Mach thread port (mach_port_t, a UInt32).
public typealias thread_t = UInt32

// Apple Darwin: struct stat carries st_birthtimespec, the file's creation time. Glibc's stat has no
// such field, so it is declared here with the Darwin name.
extension stat {
    public var st_birthtimespec: timespec { st_mtim }
}

import Foundation

// Established by: ProcessInfo.thermalState - Foundation documents `var thermalState: ProcessInfo.ThermalState`
// with cases nominal, fair, serious, critical. Linux Foundation has no such property, so it is modelled here.
public extension ProcessInfo {
    enum ThermalState: Int, Sendable {
        case nominal = 0
        case fair = 1
        case serious = 2
        case critical = 3
    }
    var thermalState: ThermalState { .nominal }
}

// Established by: struct stat's macOS field names - Darwin's <sys/stat.h> spells the timestamps
// st_atimespec / st_mtimespec / st_ctimespec, glibc spells the same fields st_atim / st_mtim / st_ctim.
// These are the macOS names the product compiles against, provided here so a Darwin-only field name is not
// read as a product error. (The same shim apptarget writes for its module pass.)
public extension stat {
    var st_atimespec: timespec { st_atim }
    var st_mtimespec: timespec { st_mtim }
    var st_ctimespec: timespec { st_ctim }
}
