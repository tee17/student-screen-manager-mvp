import Foundation

enum Logger {
    private static let queue = DispatchQueue(label: "StudentScreenManagerMac.Logger")

    static func info(_ message: String) {
        write(level: "INFO", message: message)
    }

    static func error(_ message: String) {
        write(level: "ERROR", message: message)
    }

    private static func write(level: String, message: String) {
        queue.async {
            let line = "\(Clock.utcNowText()) [\(level)] \(message)\n"
            if let data = line.data(using: .utf8) {
                if FileManager.default.fileExists(atPath: AppInfo.logURL.path) {
                    if let handle = try? FileHandle(forWritingTo: AppInfo.logURL) {
                        _ = try? handle.seekToEnd()
                        _ = try? handle.write(contentsOf: data)
                        _ = try? handle.close()
                    }
                } else {
                    try? data.write(to: AppInfo.logURL)
                }
            }
        }
    }
}
