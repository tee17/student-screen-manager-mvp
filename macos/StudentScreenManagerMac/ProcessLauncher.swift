import Foundation

enum ProcessLauncher {
    static func launch(mode: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: AppInfo.executablePath)
        process.arguments = [mode]
        try? process.run()
    }

    static func isGuardianAlive() -> Bool {
        guard let pidString = try? String(contentsOf: AppInfo.pidURL, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines),
              let pid = Int32(pidString)
        else {
            return false
        }

        return kill(pid, 0) == 0
    }
}
