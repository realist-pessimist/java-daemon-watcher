import Foundation

enum JpsLocator {
    static func findJps() async -> String? {
        // 1. $JAVA_HOME/bin/jps
        if let javaHome = ProcessInfo.processInfo.environment["JAVA_HOME"] {
            let path = "\(javaHome)/bin/jps"
            if FileManager.default.isExecutableFile(atPath: path) {
                return path
            }
        }

        // 2. SDKMAN
        let sdkmanPath = NSHomeDirectory() + "/.sdkman/candidates/java/current/bin/jps"
        if FileManager.default.isExecutableFile(atPath: sdkmanPath) {
            return sdkmanPath
        }

        // 3. /usr/libexec/java_home
        if let javaHomePath = try? await ShellExecutor.run(
            "/usr/libexec/java_home",
            timeoutSeconds: 3
        ), javaHomePath.exitCode == 0 {
            let path = javaHomePath.stdout.trimmingCharacters(in: .whitespacesAndNewlines) + "/bin/jps"
            if FileManager.default.isExecutableFile(atPath: path) {
                return path
            }
        }

        // 4. which jps (PATH fallback via shell)
        if let whichResult = try? await ShellExecutor.runShell("which jps", timeoutSeconds: 3),
           whichResult.exitCode == 0 {
            let path = whichResult.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
            if !path.isEmpty && FileManager.default.isExecutableFile(atPath: path) {
                return path
            }
        }

        return nil
    }
}
