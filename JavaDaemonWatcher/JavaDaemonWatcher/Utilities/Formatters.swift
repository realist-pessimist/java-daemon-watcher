import Foundation

enum Formatters {
    static func memoryString(_ bytes: UInt64) -> String {
        if bytes >= 1_099_511_627_776 {
            let tb = Double(bytes) / 1_099_511_627_776
            return String(format: "%.1f TB", tb)
        } else if bytes >= 1_073_741_824 {
            let gb = Double(bytes) / 1_073_741_824
            return String(format: "%.1f GB", gb)
        } else {
            let mb = Double(bytes) / 1_048_576
            return String(format: "%.0f MB", mb)
        }
    }

    static func compactNumber(_ value: Int) -> String {
        if value >= 1_000_000 {
            let m = Double(value) / 1_000_000
            return m.truncatingRemainder(dividingBy: 1) == 0
                ? String(format: "%.0fM", m)
                : String(format: "%.1fM", m)
        } else if value >= 1_000 {
            let k = Double(value) / 1_000
            return k.truncatingRemainder(dividingBy: 1) == 0
                ? String(format: "%.0fK", k)
                : String(format: "%.1fK", k)
        }
        return "\(value)"
    }

    static func durationString(from date: Date) -> String {
        let seconds = Int(-date.timeIntervalSinceNow)
        if seconds < 60 {
            return "\(seconds)s"
        } else if seconds < 3600 {
            return "\(seconds / 60)m"
        } else {
            let hours = seconds / 3600
            let minutes = (seconds % 3600) / 60
            if minutes == 0 {
                return "\(hours)h"
            }
            return "\(hours)h \(minutes)m"
        }
    }
}
