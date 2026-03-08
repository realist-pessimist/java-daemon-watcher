import Foundation

struct ClearRecord: Codable, Sendable {
    let pid: Int32
    let type: DaemonType
    let clearedAt: Date
    let freedMemoryBytes: UInt64
    let wasAutoClear: Bool

    private enum CodingKeys: String, CodingKey {
        case pid, type
        case clearedAt = "killedAt"
        case freedMemoryBytes
        case wasAutoClear = "wasAutoKill"
    }
}

struct Statistics: Sendable {
    let todayClears: Int
    let todayFreedBytes: UInt64
    let allTimeClears: Int
    let allTimeFreedBytes: UInt64

    static let empty = Statistics(todayClears: 0, todayFreedBytes: 0, allTimeClears: 0, allTimeFreedBytes: 0)
}
