import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let popoverSize = NSSize(width: 360, height: 280)
    private let windowSize = NSSize(width: 420, height: 340)
    private let viewModel = DaemonWatcherViewModel()
    private let popover = NSPopover()
    private var statusItem: NSStatusItem?
    private var mainWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.accessory)

        viewModel.start()
        configurePopover()
        configureStatusItem()
        showMainWindow()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showMainWindow()
        return true
    }

    private func configurePopover() {
        let rootView = MenuBarView(
            viewModel: viewModel,
            onOpenWindow: { [weak self] in
                self?.showMainWindow()
                self?.popover.performClose(nil)
            }
        )
        .frame(width: popoverSize.width, height: popoverSize.height, alignment: .top)

        popover.behavior = .transient
        popover.contentSize = popoverSize
        popover.contentViewController = NSHostingController(rootView: rootView)
    }

    private func configureStatusItem() {
        let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        guard let button = statusItem.button else { return }

        button.image = MenuBarIconProvider.icon()
        button.imagePosition = .imageOnly
        button.imageScaling = .scaleProportionallyUpOrDown
        button.toolTip = "Java Daemon Watcher"
        button.target = self
        button.action = #selector(togglePopover(_:))

        self.statusItem = statusItem
    }

    private func showMainWindow() {
        if mainWindow == nil {
            createMainWindow()
        }

        guard let mainWindow else { return }
        NSApplication.shared.setActivationPolicy(.regular)
        mainWindow.makeKeyAndOrderFront(nil)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    private func createMainWindow() {
        let rootView = MenuBarView(viewModel: viewModel)
        let hostingController = NSHostingController(rootView: rootView)
        let window = NSWindow(contentViewController: hostingController)

        window.title = "Java Daemon Watcher"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.setContentSize(windowSize)
        window.minSize = NSSize(width: 360, height: 300)
        window.center()
        window.isReleasedWhenClosed = false
        window.delegate = self

        mainWindow = window
    }

    func windowWillClose(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.accessory)
    }

    @objc
    private func togglePopover(_ sender: Any?) {
        guard let button = statusItem?.button else { return }

        if popover.isShown {
            popover.performClose(sender)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApplication.shared.activate(ignoringOtherApps: true)
        }
    }
}

private enum MenuBarIconProvider {
    @MainActor
    static func icon() -> NSImage {
        let icon = NSApp.applicationIconImage.copy() as? NSImage ?? NSImage()
        icon.size = NSSize(width: 18, height: 18)
        return icon
    }
}
