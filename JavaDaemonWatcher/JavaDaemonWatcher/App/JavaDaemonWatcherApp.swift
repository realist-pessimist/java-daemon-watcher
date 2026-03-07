import SwiftUI

@main
struct JavaDaemonWatcherApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @State private var viewModel = DaemonWatcherViewModel()

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(viewModel: viewModel)
                .onAppear {
                    viewModel.start()
                }
        } label: {
            HStack(spacing: 2) {
                Image(systemName: "cup.and.heat.waves")
                if viewModel.daemonCount > 0 {
                    Text("\(viewModel.daemonCount)")
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.accessory)
    }
}
