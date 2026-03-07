import Foundation

enum ShellError: Error, LocalizedError {
    case executionFailed(command: String, exitCode: Int32, stderr: String)
    case timeout(command: String)

    var errorDescription: String? {
        switch self {
        case .executionFailed(let cmd, let code, let stderr):
            return "Command '\(cmd)' failed with exit code \(code): \(stderr)"
        case .timeout(let cmd):
            return "Command '\(cmd)' timed out"
        }
    }
}

struct ShellResult {
    let stdout: String
    let stderr: String
    let exitCode: Int32
}

enum ShellExecutor {
    static func run(
        _ command: String,
        arguments: [String] = [],
        timeoutSeconds: Double = 5
    ) async throws -> ShellResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: command)
        process.arguments = arguments

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        return try await withCheckedThrowingContinuation { continuation in
            let workItem = DispatchWorkItem {
                if process.isRunning {
                    process.terminate()
                }
            }
            DispatchQueue.global().asyncAfter(
                deadline: .now() + timeoutSeconds,
                execute: workItem
            )

            do {
                try process.run()
                process.waitUntilExit()
                workItem.cancel()

                let stdoutData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
                let stderrData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
                let stdout = String(data: stdoutData, encoding: .utf8) ?? ""
                let stderr = String(data: stderrData, encoding: .utf8) ?? ""

                if process.terminationReason == .uncaughtSignal {
                    continuation.resume(throwing: ShellError.timeout(command: command))
                } else {
                    continuation.resume(returning: ShellResult(
                        stdout: stdout,
                        stderr: stderr,
                        exitCode: process.terminationStatus
                    ))
                }
            } catch {
                workItem.cancel()
                continuation.resume(throwing: error)
            }
        }
    }

    static func runShell(_ commandLine: String, timeoutSeconds: Double = 5) async throws -> ShellResult {
        try await run("/bin/zsh", arguments: ["-c", commandLine], timeoutSeconds: timeoutSeconds)
    }
}
