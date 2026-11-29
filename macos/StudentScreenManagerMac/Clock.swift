import Foundation

enum Clock {
    static func todayKey() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = AppInfo.dateFormat
        return formatter.string(from: Date())
    }

    static func utcNowText() -> String {
        ISO8601DateFormatter().string(from: Date())
    }

    static func parseUTC(_ value: String) -> Date? {
        guard !value.isEmpty else { return nil }
        return ISO8601DateFormatter().date(from: value)
    }

    static func minutesText(_ minutes: Double) -> String {
        if minutes < 1 {
            return "\(Int(minutes * 60)) 秒"
        }
        if minutes >= 100 {
            return String(format: "%.0f 分钟", minutes)
        }
        return String(format: "%.1f 分钟", minutes)
    }

    static func countdownText(_ totalSeconds: Int) -> String {
        let seconds = max(0, totalSeconds)
        let minutePart = seconds / 60
        let secondPart = seconds % 60
        return String(format: "%02d:%02d", minutePart, secondPart)
    }
}
