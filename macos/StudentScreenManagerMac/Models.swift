import Foundation

enum GradeBands {
    static let kindergarten = "幼儿园"
    static let primaryLower = "小学低年级"
    static let primaryUpper = "小学高年级"
    static let juniorHigh = "初中"
    static let seniorHigh = "高中"

    static let all = [
        kindergarten,
        primaryLower,
        primaryUpper,
        juniorHigh,
        seniorHigh
    ]
}

enum Subjects {
    static let chinese = "语文"
    static let math = "数学"
    static let english = "英语"

    static let all = [chinese, math, english]
}

enum Difficulties {
    static let easy = "easy"
    static let medium = "medium"
    static let hard = "hard"

    static let all = [easy, medium, hard]

    static func label(for difficulty: String) -> String {
        switch difficulty {
        case easy: return "简单"
        case medium: return "中等"
        case hard: return "困难"
        default: return difficulty
        }
    }
}

enum LockReasons {
    static let none = ""
    static let sessionLimit = "session_limit"
    static let dailyLimit = "daily_limit"
    static let quietHours = "quiet_hours"
    static let manual = "manual"
}

struct ChildProfile: Codable {
    var childName: String
    var age: Int
    var gradeBand: String
}

struct TimePolicy: Codable {
    var reminderMinutes: Int
    var sessionLimitMinutes: Int
    var dailyLimitMinutes: Int
    var quietHoursStart: String
    var quietHoursEnd: String
    var maxQuizUnlocksPerDay: Int
    var dailyQuizCapMinutes: Int
    var parentOverrideMinutes: Int
    var restUnlockMinutes: Int
    var autoStartEnabled: Bool
}

struct UnlockPack: Codable, Equatable {
    var difficulty: String
    var questionCount: Int
    var hintsEnabled: Bool
    var retriesPerQuestion: Int
    var rewardMinutes: Int
}

struct QuestionItem: Codable, Identifiable {
    var id: String
    var gradeBand: String
    var subject: String
    var difficulty: String
    var prompt: String
    var options: [String]
    var answerIndex: Int
    var hint: String
    var explanation: String
    var reviewStatus: String
}

struct QuizSessionState: Codable {
    var isActive: Bool
    var subject: String
    var difficulty: String
    var currentQuestionIndex: Int
    var questionIDs: [String]
    var correctCount: Int
    var earnedMinutes: Int
    var lastFeedback: String
}

struct RuntimeState: Codable {
    var lastActiveDate: String
    var currentSessionMinutes: Double
    var todayUsageMinutes: Double
    var sessionAllowanceMinutes: Double
    var quizBonusGrantedTodayMinutes: Double
    var parentGrantedTodayMinutes: Double
    var reminderShown: Bool
    var isLocked: Bool
    var lockReason: String
    var lockMessage: String
    var restEndsAtUTC: String
    var cooldownEndsAtUTC: String
    var quizUnlockSuccessCountToday: Int
    var activeQuizSession: QuizSessionState
    var lastHeartbeatUTC: String
    var quietHoursOverrideUntilUTC: String
}

struct AppSettings: Codable {
    var childProfile: ChildProfile
    var timePolicy: TimePolicy
    var unlockPacks: [String: UnlockPack]
    var enabledSubjects: [String]
    var allowedDifficulties: [String]
    var parentPasswordHash: String
    var parentPasswordSalt: String
    var createdAtUTC: String
    var updatedAtUTC: String
}

struct UnlockAttempt: Codable, Identifiable {
    var id: Int64
    var type: String
    var subject: String
    var difficulty: String
    var success: Bool
    var rewardMinutes: Int
    var answeredAtUTC: String
    var durationSeconds: Int
    var note: String
}

struct ParentOverride: Codable, Identifiable {
    var id: Int64
    var minutesGranted: Int
    var reason: String
    var createdAtUTC: String
}

struct UsageEvent: Codable, Identifiable {
    var id: Int64
    var category: String
    var timestampUTC: String
    var payload: String
}

struct AppSnapshot {
    var settings: AppSettings
    var runtime: RuntimeState
    var recentEvents: [UsageEvent]
    var recentAttempts: [UnlockAttempt]
}

struct UnlockPackOption: Identifiable {
    var id: String { difficulty }
    var difficulty: String
    var difficultyLabel: String
    var questionCount: Int
    var rewardMinutes: Int
    var hintsEnabled: Bool
    var retriesPerQuestion: Int
    var isAvailable: Bool
    var disabledReason: String
}

struct UsageSession: Codable, Identifiable {
    var id: Int64
    var startTimeUTC: String
    var endTimeUTC: String
    var durationMinutes: Double
    var quizUsed: Bool
    var unlockDurationMinutes: Double
    var usedUpPercentage: Double
    var isAdminOverride: Bool
}

struct DailySummary: Codable, Identifiable {
    var id: Int64
    var dateKey: String
    var totalUsageMinutes: Double
    var sessionCount: Int
    var quizCount: Int
    var avgAccuracy: Double
    var favoriteSubject: String
    var peakUsageHour: Int
}

struct QuizDetailRecord: Codable, Identifiable {
    var id: Int64
    var timestampUTC: String
    var gradeBand: String
    var subject: String
    var difficulty: String
    var questionsCount: Int
    var correctCount: Int
    var accuracy: Double
    var earnedMinutes: Double
    var eyeCareTipShown: Bool
}

struct EyeCareTip: Codable, Identifiable {
    var id: Int64
    var text: String
    var icon: String
    var minGradeBand: String
    var maxGradeBand: String
    var category: String
}

struct AdminAuditLog: Codable, Identifiable {
    var id: Int64
    var action: String
    var detail: String
    var timestampUTC: String
}

struct QuizAnswerResult {
    var success: Bool
    var shouldRetry: Bool
    var moveNext: Bool
    var message: String
    var rewardMinutes: Int
}

extension TimePolicy {
    private enum CodingKeys: String, CodingKey {
        case reminderMinutes, sessionLimitMinutes, dailyLimitMinutes
        case quietHoursStart, quietHoursEnd, maxQuizUnlocksPerDay
        case dailyQuizCapMinutes, parentOverrideMinutes, restUnlockMinutes, autoStartEnabled
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        reminderMinutes = try c.decodeIfPresent(Int.self, forKey: .reminderMinutes) ?? 25
        sessionLimitMinutes = try c.decodeIfPresent(Int.self, forKey: .sessionLimitMinutes) ?? 30
        dailyLimitMinutes = try c.decodeIfPresent(Int.self, forKey: .dailyLimitMinutes) ?? 90
        quietHoursStart = try c.decodeIfPresent(String.self, forKey: .quietHoursStart) ?? "21:00"
        quietHoursEnd = try c.decodeIfPresent(String.self, forKey: .quietHoursEnd) ?? "07:00"
        maxQuizUnlocksPerDay = try c.decodeIfPresent(Int.self, forKey: .maxQuizUnlocksPerDay) ?? 5
        // -1 表示旧数据未包含该字段，由 GuardianEngine 按年级回填
        dailyQuizCapMinutes = try c.decodeIfPresent(Int.self, forKey: .dailyQuizCapMinutes) ?? -1
        parentOverrideMinutes = try c.decodeIfPresent(Int.self, forKey: .parentOverrideMinutes) ?? 30
        restUnlockMinutes = try c.decodeIfPresent(Int.self, forKey: .restUnlockMinutes) ?? 5
        autoStartEnabled = try c.decodeIfPresent(Bool.self, forKey: .autoStartEnabled) ?? true
    }
}
