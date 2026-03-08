import Foundation

actor StatisticsStore {
    private let fileURL: URL
    private var records: [ClearRecord] = []
    private static let pruneAge: TimeInterval = 90 * 24 * 3600

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("JavaDaemonWatcher", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.fileURL = dir.appendingPathComponent("statistics.json")
    }

    func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        records = (try? JSONDecoder.withISO8601.decode([ClearRecord].self, from: data)) ?? []
    }

    func record(_ clearRecord: ClearRecord) {
        records.append(clearRecord)
        prune()
        save()
    }

    func computeStatistics() -> Statistics {
        let today = records.filter { Calendar.current.isDateInToday($0.clearedAt) }
        return Statistics(
            todayClears: today.count,
            todayFreedBytes: today.reduce(0) { $0 + $1.freedMemoryBytes },
            allTimeClears: records.count,
            allTimeFreedBytes: records.reduce(0) { $0 + $1.freedMemoryBytes }
        )
    }

    private func prune() {
        let cutoff = Date().addingTimeInterval(-Self.pruneAge)
        records.removeAll { $0.clearedAt < cutoff }
    }

    private func save() {
        guard let data = try? JSONEncoder.withISO8601.encode(records) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}

private extension JSONDecoder {
    static let withISO8601: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}

private extension JSONEncoder {
    static let withISO8601: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()
}
