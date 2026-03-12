import Foundation
import SwiftUI

@Observable
@MainActor
final class DaemonWatcherViewModel {
    var daemons: [JavaDaemon] = []
    var statistics: Statistics = .empty
    var jpsPath: String?
    var errorMessage: String?
    var isScanning = false

    let settings = SettingsStore()
    private let statsStore = StatisticsStore()
    private var scanTask: Task<Void, Never>?

    var idleDaemons: [JavaDaemon] {
        daemons.filter(\.isIdle)
    }

    var daemonCount: Int {
        daemons.count
    }

    func start() {
        Task {
            await statsStore.load()
            statistics = await statsStore.computeStatistics()
            jpsPath = await JpsLocator.findJps()
            if jpsPath == nil {
                errorMessage = "JDK not found — jps is required to detect Java daemons.\n\nInstall a JDK (e.g. brew install openjdk) or set JAVA_HOME.\nSearched: JAVA_HOME, SDKMAN (~/.sdkman), /usr/libexec/java_home, PATH"
            }
            startScanLoop()
        }
    }

    func stop() {
        scanTask?.cancel()
        scanTask = nil
    }

    func refresh() {
        Task { await scan() }
    }

    func clearDaemon(_ daemon: JavaDaemon, auto: Bool = false) {
        Task {
            let result = await DaemonClearer.clear(pid: daemon.id, memorySample: daemon.memoryBytes)
            switch result {
            case .cleared(let freedBytes):
                let record = ClearRecord(
                    pid: daemon.id,
                    type: daemon.type,
                    clearedAt: Date(),
                    freedMemoryBytes: freedBytes,
                    wasAutoClear: auto
                )
                await statsStore.record(record)
                statistics = await statsStore.computeStatistics()
                daemons.removeAll { $0.id == daemon.id }
            case .alreadyDead:
                daemons.removeAll { $0.id == daemon.id }
            case .failed(let msg):
                errorMessage = msg
            }
        }
    }

    func clearAllIdle() {
        let idle = idleDaemons
        Task {
            var failures: [String] = []
            await withTaskGroup(of: (pid_t, ClearResult).self) { group in
                for daemon in idle {
                    group.addTask {
                        let result = await DaemonClearer.clear(pid: daemon.id, memorySample: daemon.memoryBytes)
                        return (daemon.id, result)
                    }
                }
                for await (pid, result) in group {
                    switch result {
                    case .cleared(let freedBytes):
                        if let daemon = idle.first(where: { $0.id == pid }) {
                            let record = ClearRecord(
                                pid: pid,
                                type: daemon.type,
                                clearedAt: Date(),
                                freedMemoryBytes: freedBytes,
                                wasAutoClear: false
                            )
                            await statsStore.record(record)
                        }
                        daemons.removeAll { $0.id == pid }
                    case .alreadyDead:
                        daemons.removeAll { $0.id == pid }
                    case .failed(let msg):
                        failures.append("PID \(pid): \(msg)")
                    }
                }
            }
            statistics = await statsStore.computeStatistics()
            if !failures.isEmpty {
                errorMessage = "Failed to clear \(failures.count) daemon(s):\n" + failures.joined(separator: "\n")
            }
        }
    }

    // MARK: - Private

    private func startScanLoop() {
        scanTask?.cancel()
        scanTask = Task {
            while !Task.isCancelled {
                await scan()
                try? await Task.sleep(for: .seconds(settings.scanIntervalSeconds))
            }
        }
    }

    private func scan() async {
        guard let jps = jpsPath else {
            jpsPath = await JpsLocator.findJps()
            if jpsPath == nil {
                errorMessage = "jps not found — install a JDK or set JAVA_HOME.\n\nSearched: JAVA_HOME, SDKMAN (~/.sdkman), /usr/libexec/java_home, PATH"
            }
            return
        }

        isScanning = true
        defer { isScanning = false }

        do {
            let detected = try await DaemonDetector.detect(jpsPath: jps)
            let pids = detected.map(\.pid)
            let stats = (try? await DaemonDetector.fetchProcessStats(pids: pids)) ?? [:]

            let detectedPids = Set(detected.map(\.pid))

            // Remove daemons that are no longer running
            daemons.removeAll { !detectedPids.contains($0.id) }

            for d in detected {
                let memory = stats[d.pid]?.memory ?? 0
                let cpu = stats[d.pid]?.cpu ?? 0

                if let idx = daemons.firstIndex(where: { $0.id == d.pid }) {
                    daemons[idx].memoryBytes = memory
                    ProcessMonitor.updateIdleState(daemon: &daemons[idx], newCpu: cpu)
                } else {
                    let newDaemon = JavaDaemon(
                        id: d.pid,
                        type: d.type,
                        className: d.className,
                        memoryBytes: memory,
                        cpuPercent: cpu,
                        cpuSamples: [cpu],
                        idleSince: nil,
                        firstSeenAt: Date()
                    )
                    daemons.append(newDaemon)
                }
            }

            // Auto-clear check
            if settings.autoClearEnabled {
                let threshold = TimeInterval(settings.idleThresholdMinutes * 60)
                let now = Date()
                let toClear = daemons.filter { daemon in
                    guard let idleSince = daemon.idleSince else { return false }
                    return now.timeIntervalSince(idleSince) >= threshold
                }
                for daemon in toClear {
                    clearDaemon(daemon, auto: true)
                }
            }

            statistics = await statsStore.computeStatistics()
            errorMessage = nil
        } catch {
            errorMessage = formatError(error)
        }
    }

    private func formatError(_ error: Error) -> String {
        if let shellError = error as? ShellError {
            switch shellError {
            case .executionFailed(let cmd, let code, let stderr):
                return "Command failed: \(cmd) (exit code \(code))\n\(stderr)"
            case .timeout(let cmd):
                return "Command timed out: \(cmd)\n\nThe process did not respond within the timeout period. Check if your system is under heavy load."
            }
        }
        let nsError = error as NSError
        return "\(error.localizedDescription)\n\n[Error domain: \(nsError.domain), code: \(nsError.code)]"
    }
}
