import Foundation

enum PolicyCatalog {
    static func defaultSettings() -> AppSettings {
        let salt = SecurityUtil.createSalt()
        let child = ChildProfile(childName: "小明", age: 11, gradeBand: GradeBands.primaryUpper)
        let policy = timePolicy(for: child.gradeBand)
        let createdAt = Clock.utcNowText()
        return AppSettings(
            childProfile: child,
            timePolicy: policy,
            unlockPacks: unlockPacks(),
            enabledSubjects: Subjects.all,
            allowedDifficulties: allowedDifficulties(for: child.gradeBand),
            parentPasswordHash: SecurityUtil.hashPassword("1234", salt: salt),
            parentPasswordSalt: salt,
            createdAtUTC: createdAt,
            updatedAtUTC: createdAt
        )
    }

    static func defaultRuntime(settings: AppSettings) -> RuntimeState {
        RuntimeState(
            lastActiveDate: Clock.todayKey(),
            currentSessionMinutes: 0,
            todayUsageMinutes: 0,
            sessionAllowanceMinutes: Double(settings.timePolicy.sessionLimitMinutes),
            quizBonusGrantedTodayMinutes: 0,
            parentGrantedTodayMinutes: 0,
            reminderShown: false,
            isLocked: false,
            lockReason: LockReasons.none,
            lockMessage: "",
            restEndsAtUTC: "",
            cooldownEndsAtUTC: "",
            quizUnlockSuccessCountToday: 0,
            activeQuizSession: QuizSessionState(
                isActive: false,
                subject: "",
                difficulty: "",
                currentQuestionIndex: 0,
                questionIDs: [],
                correctCount: 0,
                earnedMinutes: 0,
                lastFeedback: ""
            ),
            lastHeartbeatUTC: "",
            quietHoursOverrideUntilUTC: ""
        )
    }

    static func timePolicy(for gradeBand: String) -> TimePolicy {
        var reminder = 25
        var session = 30
        var daily = 90

        switch gradeBand {
        case GradeBands.kindergarten:
            reminder = 15
            session = 20
            daily = 45
        case GradeBands.primaryLower:
            reminder = 20
            session = 25
            daily = 60
        case GradeBands.primaryUpper:
            reminder = 25
            session = 30
            daily = 90
        case GradeBands.juniorHigh:
            reminder = 30
            session = 40
            daily = 120
        case GradeBands.seniorHigh:
            reminder = 35
            session = 45
            daily = 150
        default:
            break
        }

        return TimePolicy(
            reminderMinutes: reminder,
            sessionLimitMinutes: session,
            dailyLimitMinutes: daily,
            quietHoursStart: "21:00",
            quietHoursEnd: "07:00",
            maxQuizUnlocksPerDay: 5,
            dailyQuizCapMinutes: defaultQuizCapMinutes(for: gradeBand),
            parentOverrideMinutes: 30,
            restUnlockMinutes: 5,
            autoStartEnabled: true
        )
    }

    static func defaultQuizCapMinutes(for gradeBand: String) -> Int {
        switch gradeBand {
        case GradeBands.kindergarten: return 15
        case GradeBands.primaryLower: return 20
        case GradeBands.primaryUpper: return 30
        case GradeBands.juniorHigh: return 40
        case GradeBands.seniorHigh: return 50
        default: return 30
        }
    }

    static func unlockPacks() -> [String: UnlockPack] {
        [
            Difficulties.easy: UnlockPack(difficulty: Difficulties.easy, questionCount: 5, hintsEnabled: true, retriesPerQuestion: 1, rewardMinutes: 2),
            Difficulties.medium: UnlockPack(difficulty: Difficulties.medium, questionCount: 5, hintsEnabled: true, retriesPerQuestion: 1, rewardMinutes: 3),
            Difficulties.hard: UnlockPack(difficulty: Difficulties.hard, questionCount: 5, hintsEnabled: false, retriesPerQuestion: 0, rewardMinutes: 4)
        ]
    }

    static func allowedDifficulties(for gradeBand: String) -> [String] {
        switch gradeBand {
        case GradeBands.kindergarten:
            return [Difficulties.easy]
        case GradeBands.primaryLower:
            return [Difficulties.easy, Difficulties.medium]
        case GradeBands.primaryUpper:
            return [Difficulties.easy, Difficulties.medium, Difficulties.hard]
        case GradeBands.juniorHigh, GradeBands.seniorHigh:
            return [Difficulties.medium, Difficulties.hard]
        default:
            return [Difficulties.easy, Difficulties.medium]
        }
    }
}
