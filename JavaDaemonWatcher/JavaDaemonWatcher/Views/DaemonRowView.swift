import SwiftUI

struct DaemonRowView: View {
    let daemon: JavaDaemon
    let onClear: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(daemon.isIdle ? Color.orange : Color.green)
                .frame(width: 6, height: 6)

            VStack(alignment: .leading, spacing: 2) {
                Text(daemon.type.rawValue)
                    .font(.system(.callout, weight: .medium))

                HStack(spacing: 0) {
                    Text("PID \(daemon.id)")
                    Text(" · ")
                    Text(Formatters.memoryString(daemon.memoryBytes))
                    Text(" · ")
                    if let idleSince = daemon.idleSince {
                        Text("Idle \(Formatters.durationString(from: idleSince))")
                            .foregroundStyle(.orange)
                    } else {
                        Text("Active")
                            .foregroundStyle(.green)
                    }
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }

            Spacer()

            if daemon.isIdle {
                Button {
                    onClear()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }
}
