import Foundation

struct DetectedDaemon: Sendable {
    let pid: pid_t
    let type: DaemonType
    let className: String
}

enum DaemonDetector {
    static func detect(jpsPath: String) async throws -> [DetectedDaemon] {
        let result = try await ShellExecutor.run(jpsPath, arguments: ["-lv"], timeoutSeconds: 5)

        guard result.exitCode == 0 else {
            let detail = result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            throw ShellError.executionFailed(
                command: "jps -lv",
                exitCode: result.exitCode,
                stderr: detail.isEmpty ? "No output" : detail
            )
        }

        return result.stdout
            .components(separatedBy: .newlines)
            .compactMap { parseLine($0) }
    }

    private static func parseLine(_ line: String) -> DetectedDaemon? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }

        let parts = trimmed.split(separator: " ", maxSplits: 1)
        guard let pidStr = parts.first, let pid = pid_t(pidStr) else { return nil }

        let rest = parts.count > 1 ? String(parts[1]) : ""

        if let type = classifyDaemon(rest) {
            let className = rest.split(separator: " ").first.map(String.init) ?? rest
            return DetectedDaemon(pid: pid, type: type, className: className)
        }
        return nil
    }

    private static func classifyDaemon(_ text: String) -> DaemonType? {
        if text.contains("GradleDaemon") {
            return .gradle
        }
        if text.contains("KotlinCompileDaemon") || text.contains("org.jetbrains.kotlin.daemon") {
            return .kotlin
        }
        return nil
    }

    static func fetchProcessStats(pids: [pid_t]) async throws -> [pid_t: (rss: UInt64, cpu: Double)] {
        guard !pids.isEmpty else { return [:] }

        let pidArgs = pids.map(String.init).joined(separator: ",")
        let result = try await ShellExecutor.run(
            "/bin/ps",
            arguments: ["-o", "pid=,rss=,%cpu=", "-p", pidArgs],
            timeoutSeconds: 5
        )

        var stats: [pid_t: (rss: UInt64, cpu: Double)] = [:]

        for line in result.stdout.components(separatedBy: .newlines) {
            let parts = line.trimmingCharacters(in: .whitespaces)
                .split(whereSeparator: { $0.isWhitespace })
            guard parts.count >= 3,
                  let pid = pid_t(parts[0]),
                  let rssKB = UInt64(parts[1]),
                  let cpu = Double(parts[2]) else { continue }

            stats[pid] = (rss: rssKB * 1024, cpu: cpu)
        }
        return stats
    }
}
