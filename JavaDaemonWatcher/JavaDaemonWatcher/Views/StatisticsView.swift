import SwiftUI

struct StatisticsView: View {
    let statistics: Statistics

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text("Today")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(statistics.todayKills) killed")
                    .font(.caption)
                Text(Formatters.memoryString(statistics.todayFreedBytes))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            HStack {
                Text("All time")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(statistics.allTimeKills) killed")
                    .font(.caption)
                Text(Formatters.memoryString(statistics.allTimeFreedBytes))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
