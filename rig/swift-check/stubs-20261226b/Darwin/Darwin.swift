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

// MARK: - Process resource usage
// Established by: Darwin's libproc.h and resource.h - int proc_pid_rusage(int pid, int flavor, rusage_info_t *buffer),
// RUSAGE_INFO_V4, and the rusage_info_v4 record the diagnostics path reads.
public typealias rusage_info_t = UnsafeMutableRawPointer
public let RUSAGE_INFO_V4: Int32 = 4

public struct rusage_info_v4 {
    public var ri_uuid: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
                         UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8)
    public var ri_user_time: UInt64
    public var ri_system_time: UInt64
    public var ri_pkg_idle_wkups: UInt64
    public var ri_interrupt_wkups: UInt64
    public var ri_pageins: UInt64
    public var ri_wired_size: UInt64
    public var ri_resident_size: UInt64
    public var ri_phys_footprint: UInt64
    public var ri_proc_start_abstime: UInt64
    public var ri_billed_energy: UInt64
    public var ri_serviced_energy: UInt64
    public var ri_proc_exit_abstime: UInt64
    public init() {
        ri_uuid = (0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
        ri_user_time = 0; ri_system_time = 0; ri_pkg_idle_wkups = 0; ri_interrupt_wkups = 0
        ri_pageins = 0; ri_wired_size = 0; ri_resident_size = 0; ri_phys_footprint = 0
        ri_proc_start_abstime = 0; ri_proc_exit_abstime = 0
        ri_billed_energy = 0; ri_serviced_energy = 0
    }
}

// Established by: Darwin's libproc.h - `int proc_pid_rusage(int pid, int flavor, rusage_info_t *buffer)`.
// rusage_info_t is a pointer type, so the buffer parameter is a pointer to it (the tree rebinds its
// rusage_info_v4 storage to that shape before the call).
public func proc_pid_rusage(_ pid: Int32, _ flavor: Int32,
                            _ buffer: UnsafeMutablePointer<rusage_info_t?>) -> Int32 { 0 }

// Established by: Darwin's libproc.h - struct proc_fdinfo (proc_fd, proc_fdtype) and
// int proc_pidinfo(int pid, int flavor, uint64_t arg, void *buffer, int buffersize), with
// PROC_PIDLISTFDS and PROC_PIDFDVNODEPATHINFO the diagnostics path names.
public struct proc_fdinfo {
    public var proc_fd: Int32
    public var proc_fdtype: UInt32
    public init() {
        proc_fd = 0
        proc_fdtype = 0
    }
}
public let PROC_PIDLISTFDS: Int32 = 1
public let PROC_PIDFDVNODEPATHINFO: Int32 = 2
public let PROX_FDTYPE_VNODE: UInt32 = 1
public func proc_pidinfo(_ pid: Int32, _ flavor: Int32, _ arg: UInt64,
                         _ buffer: UnsafeMutableRawPointer?, _ buffersize: Int32) -> Int32 { 0 }

import Foundation

// MARK: - Foundation gap the Darwin branch reads
// Established by: Foundation on macOS, where ProcessInfo.thermalState is ProcessInfo.ThermalState
// (.nominal/.fair/.serious/.critical) and ProcessInfo.thermalStateDidChangeNotification exists.
// Linux's Foundation has neither. The tree guards this with `#if canImport(Darwin)`, which the rig's
// Darwin module makes true on Linux, so the branch compiles here. The product's own comment says
// Linux is unavailable rather than pretending to be nominal: the extra `unavailable` case lands in
// its `@unknown default` and reports .unknown, which is the closest shape a declared member can take
// to "no reading" without inventing a nominal value.
public extension ProcessInfo {
    enum ThermalState: Int {
        case nominal = 0
        case fair = 1
        case serious = 2
        case critical = 3
        case unavailable = 99
    }
    var thermalState: ProcessInfo.ThermalState { .unavailable }
    static let thermalStateDidChangeNotification = Notification.Name("NSProcessInfoThermalStateDidChangeNotification")
}
