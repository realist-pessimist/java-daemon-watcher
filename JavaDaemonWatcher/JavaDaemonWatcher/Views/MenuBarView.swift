import SwiftUI

struct MenuBarView: View {
    @Bindable var viewModel: DaemonWatcherViewModel
    @State private var showSettings = false

    var body: some View {
        VStack(spacing: 0) {
            if showSettings {
                SettingsView(settings: viewModel.settings) {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        showSettings = false
                    }
                }
            } else {
                mainContent
            }
        }
        .frame(minWidth: 320)
    }

    // MARK: - Main Content

    private var mainContent: some View {
        VStack(spacing: 0) {
            header
            Divider()

            if let error = viewModel.errorMessage {
                errorBanner(error)
                Divider()
            }

            if viewModel.daemons.isEmpty {
                emptyState
            } else {
                daemonList
            }

            Divider()
            statsBar
            Divider()
            footer
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 8) {
            Text("Daemon Watcher")
                .font(.system(.headline, design: .rounded))

            Spacer()

            if viewModel.isScanning {
                ProgressView()
                    .controlSize(.small)
                    .scaleEffect(0.7)
            }

            Button {
                viewModel.refresh()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 11, weight: .medium))
            }
            .buttonStyle(.borderless)
            .disabled(viewModel.isScanning)

            Button {
                withAnimation(.easeInOut(duration: 0.15)) {
                    showSettings = true
                }
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 11, weight: .medium))
            }
            .buttonStyle(.borderless)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    // MARK: - Error

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.yellow)
                .font(.caption2)
            Text(message)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 6) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 24, weight: .light))
                .foregroundStyle(.tertiary)
            Text("No daemons running")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
    }

    // MARK: - Daemon List

    private var daemonList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(viewModel.daemons) { daemon in
                    DaemonRowView(daemon: daemon) {
                        viewModel.killDaemon(daemon)
                    }
                    if daemon.id != viewModel.daemons.last?.id {
                        Divider()
                            .padding(.horizontal, 14)
                    }
                }
            }
        }
        .frame(maxHeight: .infinity)
    }

    // MARK: - Stats

    private var statsBar: some View {
        HStack(spacing: 0) {
            statColumn(
                label: "Today",
                kills: viewModel.statistics.todayKills,
                freed: viewModel.statistics.todayFreedBytes
            )

            Divider()
                .frame(height: 24)

            statColumn(
                label: "All time",
                kills: viewModel.statistics.allTimeKills,
                freed: viewModel.statistics.allTimeFreedBytes
            )
        }
        .padding(.vertical, 8)
    }

    private func statColumn(label: String, kills: Int, freed: UInt64) -> some View {
        VStack(spacing: 1) {
            Text(label.uppercased())
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(.tertiary)
            HStack(spacing: 4) {
                Text("\(kills) cleared")
                    .font(.system(.caption2, design: .rounded, weight: .medium))
                Text(Formatters.memoryString(freed))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Footer

    private var footer: some View {
        HStack {
            if !viewModel.idleDaemons.isEmpty {
                Button {
                    viewModel.killAllIdle()
                } label: {
                    Text("Clear \(viewModel.idleDaemons.count) idle")
                        .font(.system(.caption, weight: .medium))
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.red)
            }

            Spacer()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.borderless)
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }
}
