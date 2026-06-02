import SwiftUI

struct MenuBarView: View {
    @Bindable var viewModel: DaemonWatcherViewModel
    var onOpenWindow: (() -> Void)? = nil
    @State private var showSettings = false
    @State private var errorDismissTask: Task<Void, Never>?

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
        .frame(minWidth: 320, maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onChange(of: viewModel.errorMessage) { _, newValue in
            errorDismissTask?.cancel()
            if newValue != nil {
                errorDismissTask = Task {
                    try? await Task.sleep(for: .seconds(10))
                    if !Task.isCancelled {
                        withAnimation(.easeOut(duration: 0.2)) {
                            viewModel.errorMessage = nil
                        }
                    }
                }
            }
        }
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
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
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
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.yellow)
                    .font(.caption)
                Text("Error")
                    .font(.system(.caption, weight: .semibold))
                    .foregroundStyle(.primary)
                Spacer()
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(message, forType: .string)
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 10))
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .help("Copy error to clipboard")
                Button {
                    withAnimation(.easeOut(duration: 0.2)) {
                        viewModel.errorMessage = nil
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .semibold))
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .help("Dismiss")
            }
            Text(message)
                .font(.system(.caption2, design: .monospaced))
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.red.opacity(0.06))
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
        .padding(.vertical, 18)
    }

    // MARK: - Daemon List

    private var daemonList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(viewModel.daemons) { daemon in
                    DaemonRowView(daemon: daemon) {
                        viewModel.clearDaemon(daemon)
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
                clears: viewModel.statistics.todayClears,
                freed: viewModel.statistics.todayFreedBytes
            )

            Divider()
                .frame(height: 24)

            statColumn(
                label: "All time",
                clears: viewModel.statistics.allTimeClears,
                freed: viewModel.statistics.allTimeFreedBytes
            )
        }
        .padding(.vertical, 6)
    }

    private func statColumn(label: String, clears: Int, freed: UInt64) -> some View {
        VStack(spacing: 1) {
            Text(label.uppercased())
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(.tertiary)
            HStack(spacing: 4) {
                Text("\(Formatters.compactNumber(clears)) cleared")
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
                    viewModel.clearAllIdle()
                } label: {
                    Text("Clear \(viewModel.idleDaemons.count) idle")
                        .font(.system(.caption, weight: .medium))
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.red)
            }

            if let onOpenWindow {
                Button("Open window") {
                    onOpenWindow()
                }
                .buttonStyle(.borderless)
                .font(.caption)
                .foregroundStyle(.secondary)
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
        .padding(.vertical, 6)
    }
}
