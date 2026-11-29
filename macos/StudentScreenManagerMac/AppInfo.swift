import Foundation

enum AppInfo {
    static let appName = "学生屏幕管理软件"
    static let appVersion = "1.0.0-macos"
    static let companyName = "Student Screen Manager contributors"
    static let guardianLockName = "com.studentscreenmanager.guardian"
    static let parentLockName = "com.studentscreenmanager.parent"
    static let watchdogLockName = "com.studentscreenmanager.watchdog"
    static let launchAgentIdentifier = "com.studentscreenmanager.guardian"
    static let dateFormat = "yyyy-MM-dd"

    static var executablePath: String {
        Bundle.main.executablePath ?? CommandLine.arguments.first ?? ""
    }

    static var baseDirectory: URL {
        if let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            let dir = support.appendingPathComponent("StudentScreenManagerMac", isDirectory: true)
            if let usable = tryUsableDirectory(dir) {
                return usable
            }
        }

        let fallback = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent("runtime", isDirectory: true)
        return ensureUsableDirectory(fallback)
    }

    static var databaseURL: URL {
        baseDirectory.appendingPathComponent("student-screen-manager-mac.db")
    }

    static var runtimeDirectory: URL {
        let dir = baseDirectory.appendingPathComponent("runtime", isDirectory: true)
        return ensureUsableDirectory(dir)
    }

    static var logsDirectory: URL {
        let dir = baseDirectory.appendingPathComponent("logs", isDirectory: true)
        return ensureUsableDirectory(dir)
    }

    static var heartbeatURL: URL {
        runtimeDirectory.appendingPathComponent("guardian-heartbeat.txt")
    }

    static var pidURL: URL {
        runtimeDirectory.appendingPathComponent("guardian.pid")
    }

    static var logURL: URL {
        logsDirectory.appendingPathComponent("app.log")
    }

    static func ensureUsableDirectory(_ url: URL) -> URL {
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        let probe = url.appendingPathComponent(".write-probe")
        try? "ok".write(to: probe, atomically: true, encoding: .utf8)
        try? FileManager.default.removeItem(at: probe)
        return url
    }

    static func tryUsableDirectory(_ url: URL) -> URL? {
        do {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            let probe = url.appendingPathComponent(".write-probe")
            try "ok".write(to: probe, atomically: true, encoding: .utf8)
            try FileManager.default.removeItem(at: probe)
            return url
        } catch {
            return nil
        }
    }
}
