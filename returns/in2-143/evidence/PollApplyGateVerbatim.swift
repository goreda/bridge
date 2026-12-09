enum PollApplyGate {
    struct SidebarKey: Equatable { var time: Double; var duration: Double; var progress: Double }
    static func sidebarNeeded(last: SidebarKey?, now: SidebarKey) -> Bool { last != now }
}
