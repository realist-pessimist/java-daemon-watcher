import SwiftUI

@main
struct JavaDaemonWatcherApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @State private var viewModel = DaemonWatcherViewModel()

    var body: some Scene {
        WindowGroup {
            MenuBarView(viewModel: viewModel)
                .onAppear {
                    viewModel.start()
                }
        }
        .defaultSize(width: 400, height: 500)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Ensure the window is visible on launch
        if let window = NSApplication.shared.windows.first {
            window.makeKeyAndOrderFront(nil)
        }
        NSApplication.shared.activate(ignoringOtherApps: true)
    }
}
