import Foundation

enum DaemonType: String, Codable, Sendable {
    case gradle = "Gradle Daemon"
    case kotlin = "Kotlin Daemon"

    var icon: String {
        switch self {
        case .gradle: return "hammer.fill"
        case .kotlin: return "k.circle.fill"
        }
    }
}
