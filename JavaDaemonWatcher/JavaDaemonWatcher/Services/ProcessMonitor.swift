import Foundation

enum ProcessMonitor {
    static func updateIdleState(daemon: inout JavaDaemon, newCpu: Double) {
        daemon.cpuPercent = newCpu
        daemon.cpuSamples.append(newCpu)
        if daemon.cpuSamples.count > JavaDaemon.maxSamples {
            daemon.cpuSamples.removeFirst(daemon.cpuSamples.count - JavaDaemon.maxSamples)
        }

        let allIdle = daemon.cpuSamples.allSatisfy { $0 < JavaDaemon.cpuIdleThreshold }

        if allIdle && daemon.cpuSamples.count >= 2 {
            if daemon.idleSince == nil {
                daemon.idleSince = Date()
            }
        } else {
            daemon.idleSince = nil
        }
    }
}
