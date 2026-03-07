import Foundation

struct KillRecord: Codable, Sendable {
    let pid: Int32
    let type: DaemonType
    let killedAt: Date
    let freedMemoryBytes: UInt64
    let wasAutoKill: Bool
}

struct Statistics: Sendable {
    let todayKills: Int
    let todayFreedBytes: UInt64
    let allTimeKills: Int
    let allTimeFreedBytes: UInt64

    static let empty = Statistics(todayKills: 0, todayFreedBytes: 0, allTimeKills: 0, allTimeFreedBytes: 0)
}
