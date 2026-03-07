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

    func killDaemon(_ daemon: JavaDaemon, auto: Bool = false) {
        Task {
            let result = await DaemonKiller.kill(pid: daemon.id, memorySample: daemon.memoryBytes)
            switch result {
            case .killed(let freedBytes):
                let record = KillRecord(
                    pid: daemon.id,
                    type: daemon.type,
                    killedAt: Date(),
                    freedMemoryBytes: freedBytes,
                    wasAutoKill: auto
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

    func killAllIdle() {
        let idle = idleDaemons
        Task {
            await withTaskGroup(of: Void.self) { group in
                for daemon in idle {
                    group.addTask { @MainActor [self] in
                        let result = await DaemonKiller.kill(pid: daemon.id, memorySample: daemon.memoryBytes)
                        if case .killed(let freedBytes) = result {
                            let record = KillRecord(
                                pid: daemon.id,
                                type: daemon.type,
                                killedAt: Date(),
                                freedMemoryBytes: freedBytes,
                                wasAutoKill: false
                            )
                            await statsStore.record(record)
                        }
                        daemons.removeAll { $0.id == daemon.id }
                    }
                }
            }
            statistics = await statsStore.computeStatistics()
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
                errorMessage = "jps not found. Install a JDK to enable daemon detection."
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
                let rss = stats[d.pid]?.rss ?? 0
                let cpu = stats[d.pid]?.cpu ?? 0

                if let idx = daemons.firstIndex(where: { $0.id == d.pid }) {
                    daemons[idx].memoryBytes = rss
                    ProcessMonitor.updateIdleState(daemon: &daemons[idx], newCpu: cpu)
                } else {
                    let newDaemon = JavaDaemon(
                        id: d.pid,
                        type: d.type,
                        className: d.className,
                        memoryBytes: rss,
                        cpuPercent: cpu,
                        cpuSamples: [cpu],
                        idleSince: nil,
                        firstSeenAt: Date()
                    )
                    daemons.append(newDaemon)
                }
            }

            // Auto-kill check
            if settings.autoKillEnabled {
                let threshold = TimeInterval(settings.idleThresholdMinutes * 60)
                let now = Date()
                let toKill = daemons.filter { daemon in
                    guard let idleSince = daemon.idleSince else { return false }
                    return now.timeIntervalSince(idleSince) >= threshold
                }
                for daemon in toKill {
                    killDaemon(daemon, auto: true)
                }
            }

            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
