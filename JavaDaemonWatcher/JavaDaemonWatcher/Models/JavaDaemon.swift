import Foundation

struct JavaDaemon: Identifiable, Sendable {
    let id: pid_t
    let type: DaemonType
    let className: String
    var memoryBytes: UInt64
    var cpuPercent: Double
    var cpuSamples: [Double]
    var idleSince: Date?
    let firstSeenAt: Date

    var isIdle: Bool {
        idleSince != nil
    }

    static let cpuIdleThreshold: Double = 1.0
    static let maxSamples = 6
}
