import Foundation

final class UserAnalytics: ObservableObject {
    private let store: SQLiteStore
    private let engine: GuardianEngine

    init(store: SQLiteStore, engine: GuardianEngine) {
        self.store = store
        self.engine = engine
    }

    func logSessionEnd(startTime: Date, quizUsed: Bool, isAdminOverride: Bool) {
        let now = Date()
        let duration = now.timeIntervalSince(startTime) / 60
        let session = UsageSession(
            id: 0,
            startTimeUTC: Clock.utcNowText(),
            endTimeUTC: Clock.utcNowText(),
            durationMinutes: duration,
            quizUsed: quizUsed,
            unlockDurationMinutes: engine.runtime.sessionAllowanceMinutes,
            usedUpPercentage: min(1.0, duration / max(1, engine.runtime.sessionAllowanceMinutes)),
            isAdminOverride: isAdminOverride
        )
        store.addUsageSession(session)
    }

    func weeklyUsageReport() -> String {
        let sessions: [UsageSession] = store.loadRecentSessions(limit: 100)
        let totalMinutes = sessions.reduce(0.0) { $0 + $1.durationMinutes }
        let avgMinutes = sessions.isEmpty ? 0 : totalMinutes / Double(sessions.count)
        let peakHour = peakUsageHour(sessions: sessions)
        let quizSessions = sessions.filter { $0.quizUsed }
        let compliance = sessions.isEmpty ? 0 : quizSessions.count * 100 / sessions.count

        return """
        📊 使用报告
        总使用时长：\(Int(totalMinutes)) 分钟
        平均每次：\(Int(avgMinutes)) 分钟
        最常用时段：\(peakHour) 点
        主动答题率：\(compliance)%
        管理员干预：\(sessions.filter(\.isAdminOverride).count) 次
        """
    }

    private func peakUsageHour(sessions: [UsageSession]) -> Int {
        let formatter = ISO8601DateFormatter()
        var hourCounts: [Int: Int] = [:]
        for session in sessions {
            if let date = formatter.date(from: session.startTimeUTC) {
                let hour = Calendar.current.component(.hour, from: date)
                hourCounts[hour, default: 0] += 1
            }
        }
        return hourCounts.max(by: { $0.value < $1.value })?.key ?? 12
    }

    func subjectPerformance() -> [(String, Double)] {
        let attempts: [UnlockAttempt] = store.loadRecentAttempts(limit: 200)
        var subjectCorrect: [String: (correct: Int, total: Int)] = [:]
        for attempt in attempts {
            let subj = attempt.subject
            let current = subjectCorrect[subj] ?? (0, 0)
            subjectCorrect[subj] = (current.correct + (attempt.success ? 1 : 0), current.total + 1)
        }
        return Subjects.all.compactMap { subject in
            guard let stats = subjectCorrect[subject], stats.total > 0 else { return nil }
            return (subject, Double(stats.correct) / Double(stats.total) * 100)
        }
    }
}
