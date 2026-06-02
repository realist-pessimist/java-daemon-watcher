import SwiftUI

struct SettingsView: View {
    @Bindable var settings: SettingsStore
    var onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 8) {
                Button {
                    onDismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .semibold))
                }
                .buttonStyle(.borderless)

                Text("Settings")
                    .font(.system(.headline, design: .rounded))

                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            Divider()

            VStack(alignment: .leading, spacing: 0) {
                // Auto-clear
                Toggle("Auto-clear idle daemons", isOn: $settings.autoClearEnabled)
                    .font(.callout)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)

                if settings.autoClearEnabled {
                    HStack {
                        Text("Clear after idle for")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Picker("", selection: $settings.idleThresholdMinutes) {
                            Text("5 min").tag(5)
                            Text("10 min").tag(10)
                            Text("15 min").tag(15)
                            Text("30 min").tag(30)
                            Text("45 min").tag(45)
                            Text("1 hour").tag(60)
                            Text("2 hours").tag(120)
                        }
                        .labelsHidden()
                        .fixedSize()
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 10)
                }

                Divider()
                    .padding(.horizontal, 14)

                // Scan interval
                HStack {
                    Text("Scan interval")
                        .font(.callout)
                    Spacer()
                    Picker("", selection: $settings.scanIntervalSeconds) {
                        Text("5s").tag(5)
                        Text("10s").tag(10)
                        Text("30s").tag(30)
                        Text("60s").tag(60)
                    }
                    .labelsHidden()
                    .fixedSize()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)

                Divider()
                    .padding(.horizontal, 14)

                // Launch at login
                Toggle("Launch at login", isOn: $settings.launchAtLogin)
                    .font(.callout)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}
