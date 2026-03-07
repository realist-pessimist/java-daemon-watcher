import Darwin
import Foundation

enum KillResult: Sendable {
    case killed(freedBytes: UInt64)
    case alreadyDead
    case failed(String)
}

enum DaemonKiller {
    static func kill(pid: pid_t, memorySample: UInt64) async -> KillResult {
        // Pre-check: is the process alive?
        guard Darwin.kill(pid, 0) == 0 else {
            return .alreadyDead
        }

        let freedBytes = memorySample

        // SIGTERM — graceful shutdown
        Darwin.kill(pid, SIGTERM)

        // Wait up to 5 seconds for process to exit
        for _ in 0..<10 {
            try? await Task.sleep(for: .milliseconds(500))
            if Darwin.kill(pid, 0) != 0 {
                return .killed(freedBytes: freedBytes)
            }
        }

        // SIGKILL — force kill
        Darwin.kill(pid, SIGKILL)
        try? await Task.sleep(for: .seconds(1))

        if Darwin.kill(pid, 0) != 0 {
            return .killed(freedBytes: freedBytes)
        }

        return .failed("Process \(pid) did not terminate after SIGKILL")
    }
}
