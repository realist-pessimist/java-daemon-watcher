import Foundation
import ServiceManagement
import SwiftUI

@Observable
final class SettingsStore {
    var autoClearEnabled: Bool {
        didSet { UserDefaults.standard.set(autoClearEnabled, forKey: "autoClearEnabled") }
    }

    var idleThresholdMinutes: Int {
        didSet { UserDefaults.standard.set(idleThresholdMinutes, forKey: "idleThresholdMinutes") }
    }

    var scanIntervalSeconds: Int {
        didSet { UserDefaults.standard.set(scanIntervalSeconds, forKey: "scanIntervalSeconds") }
    }

    var launchAtLogin: Bool {
        didSet {
            UserDefaults.standard.set(launchAtLogin, forKey: "launchAtLogin")
            updateLaunchAtLogin()
        }
    }

    init() {
        let defaults = UserDefaults.standard
        defaults.register(defaults: [
            "autoClearEnabled": true,
            "idleThresholdMinutes": 10,
            "scanIntervalSeconds": 10,
            "launchAtLogin": false,
        ])
        self.autoClearEnabled = defaults.bool(forKey: "autoClearEnabled")
        self.idleThresholdMinutes = defaults.integer(forKey: "idleThresholdMinutes")
        self.scanIntervalSeconds = defaults.integer(forKey: "scanIntervalSeconds")
        self.launchAtLogin = defaults.bool(forKey: "launchAtLogin")
    }

    private func updateLaunchAtLogin() {
        if launchAtLogin {
            try? SMAppService.mainApp.register()
        } else {
            try? SMAppService.mainApp.unregister()
        }
    }
}
