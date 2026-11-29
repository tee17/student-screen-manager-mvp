import Foundation

final class GuardianEngine: ObservableObject {
    let store: SQLiteStore
    private var questions: [QuestionItem] = []
    private var random = SystemRandomNumberGenerator()

    @Published var settings: AppSettings
    @Published var runtime: RuntimeState
    @Published var showEyeCareTip: Bool = false
    @Published var currentEyeCareTip: EyeCareTip?
    private var eyeCareTipHistory: Set<String> = []
    private var settingsReloadTickCounter = 0

    init(store: SQLiteStore) {
        self.store = store
        let defaultSettings = PolicyCatalog.defaultSettings()
        self.settings = defaultSettings
        self.runtime = PolicyCatalog.defaultRuntime(settings: defaultSettings)
        reload()
    }

    func reload() {
        store.initialize()
        settings = store.loadSettings()
        normalizeTimePolicy()
        normalizeUnlockPacks()
        runtime = store.loadRuntime(defaults: settings)
        questions = store.loadQuestions()
        ensureRuntimeShape()
        saveRuntime()
    }

    private func normalizeTimePolicy() {
        guard settings.timePolicy.dailyQuizCapMinutes < 0 else { return }
        settings.timePolicy.dailyQuizCapMinutes =
            PolicyCatalog.defaultQuizCapMinutes(for: settings.childProfile.gradeBand)
        store.saveSettings(settings)
    }

    private func normalizeUnlockPacks() {
        let canonical = PolicyCatalog.unlockPacks()
        guard settings.unlockPacks != canonical else { return }
        settings.unlockPacks = canonical
        store.saveSettings(settings)
    }

    private func refreshSettingsIfNeeded() {
        settingsReloadTickCounter += 1
        guard settingsReloadTickCounter >= 30 else { return }
        settingsReloadTickCounter = 0

        let stored = store.loadSettings()
        guard stored.updatedAtUTC != settings.updatedAtUTC else { return }

        let oldSettings = settings
        settings = stored
        normalizeUnlockPacks()
        runtime = store.loadRuntime(defaults: settings)
        ensureRuntimeShape()
        logEvent(category: "settings", message: "检测到家长端配置更新，已自动同步。")

        if oldSettings.timePolicy.sessionLimitMinutes != stored.timePolicy.sessionLimitMinutes {
            runtime.sessionAllowanceMinutes = Double(stored.timePolicy.sessionLimitMinutes)
        }
        if oldSettings.timePolicy.dailyLimitMinutes != stored.timePolicy.dailyLimitMinutes {
            runtime.todayUsageMinutes = min(runtime.todayUsageMinutes, Double(stored.timePolicy.dailyLimitMinutes))
        }
        saveRuntime()
    }

    func snapshot() -> AppSnapshot {
        AppSnapshot(
            settings: settings,
            runtime: runtime,
            recentEvents: store.loadRecentEvents(limit: 20),
            recentAttempts: store.loadRecentAttempts(limit: 20)
        )
    }

    func tick(elapsedMinutes: Double) {
        let safeDelta = max(0, elapsedMinutes)
        detectDateRollover()
        detectTimeAnomaly(elapsedMinutes: safeDelta)
        refreshSettingsIfNeeded()

        if isRestActive(), let end = Clock.parseUTC(runtime.restEndsAtUTC), end <= Date() {
            completeRestUnlock()
        }

        if runtime.isLocked {
            saveRuntime()
            heartbeat()
            return
        }

        if isWithinQuietHours() {
            if isQuietHoursOverrideActive() {
                // parent has overridden quiet hours, skip auto-lock
            } else {
                lock(reason: LockReasons.quietHours, message: "现在是休息时间，叫家长来解锁")
                saveRuntime()
                heartbeat()
                return
            }
        }

        runtime.currentSessionMinutes += safeDelta
        runtime.todayUsageMinutes += safeDelta

        if !runtime.reminderShown && runtime.currentSessionMinutes >= Double(settings.timePolicy.reminderMinutes) {
            runtime.reminderShown = true
            logEvent(category: "timer", message: "已达到休息提醒阈值。")
        }

        if runtime.todayUsageMinutes >= effectiveDailyLimitMinutes() {
            lock(reason: LockReasons.dailyLimit, message: "今天时间用完了！答题赚时间或找家长")
        } else if runtime.currentSessionMinutes >= runtime.sessionAllowanceMinutes {
            lock(reason: LockReasons.sessionLimit, message: "玩很久啦，休息一下或答题")
        }

        saveRuntime()
        heartbeat()
    }

    func manualLock() {
        lock(reason: LockReasons.manual, message: "休息中，等一会儿就自动恢复")
        saveRuntime()
    }

    func autoStartQuizIfNeeded() {
        guard runtime.isLocked else { return }
        guard !isRestActive() else { return }
        guard !isCooldownActive() else { return }
        guard !isWithinQuietHours() else { return }
        guard currentQuizQuestion() == nil else { return }
        let availableDifficulties = settings.allowedDifficulties.filter {
            unlockPackDisabledReason($0).isEmpty
        }
        guard let difficulty = availableDifficulties.randomElement() else { return }
        let subject = settings.enabledSubjects.randomElement() ?? Subjects.chinese
        _ = startQuiz(subject: subject, difficulty: difficulty)
    }

    func canStartRest() -> Bool {
        runtime.isLocked && runtime.lockReason == LockReasons.sessionLimit && !isRestActive()
    }

    func startRestUnlock() -> String {
        guard canStartRest() else {
            return "当前不能通过休息恢复。"
        }
        runtime.restEndsAtUTC = Date().addingTimeInterval(Double(settings.timePolicy.restUnlockMinutes * 60)).ISO8601Format()
        logEvent(category: "rest", message: "学生开始休息倒计时。")
        saveRuntime()
        return "已经开始休息，倒计时结束后会自动恢复。"
    }

    func remainingRestSeconds() -> Int {
        guard let end = Clock.parseUTC(runtime.restEndsAtUTC) else { return 0 }
        return max(0, Int(ceil(end.timeIntervalSinceNow)))
    }

    func isRestActive() -> Bool {
        remainingRestSeconds() > 0
    }

    func remainingCooldownText() -> String {
        guard let end = Clock.parseUTC(runtime.cooldownEndsAtUTC) else { return "" }
        let seconds = max(0, Int(ceil(end.timeIntervalSinceNow)))
        return seconds > 0 ? Clock.countdownText(seconds) : ""
    }

    func isCooldownActive() -> Bool {
        !remainingCooldownText().isEmpty
    }

    func availableUnlockPackOptions() -> [UnlockPackOption] {
        settings.allowedDifficulties.compactMap { difficulty in
            guard let pack = settings.unlockPacks[difficulty] else { return nil }
            return UnlockPackOption(
                difficulty: difficulty,
                difficultyLabel: Difficulties.label(for: difficulty),
                questionCount: pack.questionCount,
                rewardMinutes: pack.rewardMinutes,
                hintsEnabled: pack.hintsEnabled,
                retriesPerQuestion: pack.retriesPerQuestion,
                isAvailable: unlockPackDisabledReason(difficulty).isEmpty,
                disabledReason: unlockPackDisabledReason(difficulty)
            )
        }
    }

    func startQuiz(subject: String, difficulty: String, force: Bool = false) -> String {
        guard runtime.isLocked else { return "当前没有处于锁定状态。" }
        if isWithinQuietHours(), !force { return "安静时段只能由家长放行。" }
        if isCooldownActive(), !force { return "答题恢复正在冷却，请稍后再试。" }
        if !settings.enabledSubjects.contains(subject) { return "该学科当前未启用。" }
        if !settings.allowedDifficulties.contains(difficulty) { return "该难度不适用于当前年级。" }

        if !force {
            let disabledReason = unlockPackDisabledReason(difficulty)
            if !disabledReason.isEmpty { return disabledReason }
        }

        guard let pack = settings.unlockPacks[difficulty] else { return "恢复包不存在。" }

        let desiredCount = max(1, pack.questionCount)
        let availableQuestions = questions.filter {
            $0.reviewStatus == "approved" || $0.reviewStatus == "imported"
        }

        var pool = availableQuestions.filter {
            $0.subject == subject &&
            $0.difficulty == difficulty &&
            $0.gradeBand == settings.childProfile.gradeBand
        }

        if pool.count < desiredCount {
            pool = availableQuestions.filter { $0.subject == subject && $0.difficulty == difficulty }
        }

        if pool.count < desiredCount {
            pool = availableQuestions.filter { $0.subject == subject && $0.gradeBand == settings.childProfile.gradeBand }
        }

        if pool.count < desiredCount {
            pool = availableQuestions.filter { $0.subject == subject }
        }

        guard !pool.isEmpty else { return "当前没有可用题目。" }
        let selected = Array(pool.shuffled().prefix(desiredCount))
        runtime.activeQuizSession = QuizSessionState(
            isActive: true,
            subject: subject,
            difficulty: difficulty,
            currentQuestionIndex: 0,
            questionIDs: selected.map(\.id),
            correctCount: 0,
            earnedMinutes: 0,
            lastFeedback: ""
        )
        logEvent(category: "quiz", message: "已开始 \(subject) / \(Difficulties.label(for: difficulty)) 恢复包。")
        saveRuntime()
        return ""
    }

    func currentQuizQuestion() -> QuestionItem? {
        guard runtime.activeQuizSession.isActive else { return nil }
        let questionID = runtime.activeQuizSession.questionIDs[runtime.activeQuizSession.currentQuestionIndex]
        return questions.first(where: { $0.id == questionID })
    }

    func submitQuizAnswer(_ selectedIndex: Int) -> QuizAnswerResult {
        guard runtime.activeQuizSession.isActive else {
            return QuizAnswerResult(success: false, shouldRetry: false, moveNext: false, message: "当前没有正在进行的恢复包。", rewardMinutes: 0)
        }
        guard let question = currentQuizQuestion() else {
            return QuizAnswerResult(success: false, shouldRetry: false, moveNext: false, message: "题目不存在。", rewardMinutes: 0)
        }
        guard settings.unlockPacks[runtime.activeQuizSession.difficulty] != nil else {
            return QuizAnswerResult(success: false, shouldRetry: false, moveNext: false, message: "恢复包不存在。", rewardMinutes: 0)
        }

        let position = runtime.activeQuizSession.currentQuestionIndex
        let isCorrect = selectedIndex == question.answerIndex
        let isLast = position + 1 >= runtime.activeQuizSession.questionIDs.count

        var earnedThisAnswer = 0
        if isCorrect {
            runtime.activeQuizSession.correctCount += 1
            let dailyCap = dailyQuizCapMinutes()
            let confirmedToday = Int(runtime.quizBonusGrantedTodayMinutes)
            let remainingCap = max(0, dailyCap - confirmedToday - runtime.activeQuizSession.earnedMinutes)
            let perCorrect = settings.unlockPacks[runtime.activeQuizSession.difficulty]?.rewardMinutes ?? 1
            if remainingCap > 0 {
                earnedThisAnswer = min(perCorrect, remainingCap)
                runtime.activeQuizSession.earnedMinutes += earnedThisAnswer
                logEvent(category: "quiz", message: "回答正确，本题可获得 \(earnedThisAnswer) 分钟，全部答对后发放。")
            } else {
                logEvent(category: "quiz", message: "回答正确，但今日答题时长已达上限。")
            }
        }

        if isLast {
            let finishedSession = runtime.activeQuizSession
            runtime.activeQuizSession.isActive = false
            let allCorrect = finishedSession.correctCount == finishedSession.questionIDs.count
            let totalEarned = allCorrect ? finishedSession.earnedMinutes : 0
            if allCorrect && totalEarned > 0 {
                runtime.quizBonusGrantedTodayMinutes += Double(totalEarned)
                runtime.sessionAllowanceMinutes = runtime.currentSessionMinutes + Double(totalEarned)
                runtime.quizUnlockSuccessCountToday += 1
                unlock()
                logEvent(category: "unlock", message: "答题全对，共获得 \(totalEarned) 分钟使用时长。")
                store.addUnlockAttempt(UnlockAttempt(id: 0, type: "quiz", subject: finishedSession.subject, difficulty: finishedSession.difficulty, success: true, rewardMinutes: totalEarned, answeredAtUTC: Clock.utcNowText(), durationSeconds: 0, note: "\(finishedSession.correctCount)/\(finishedSession.questionIDs.count) 题全对，获得 \(totalEarned) 分钟"))
                saveRuntime()
                return QuizAnswerResult(success: true, shouldRetry: false, moveNext: false, message: "全部答对！共获得 \(totalEarned) 分钟电脑使用时间。", rewardMinutes: totalEarned)
            } else {
                runtime.activeQuizSession.earnedMinutes = 0
                runtime.cooldownEndsAtUTC = Date().addingTimeInterval(60).ISO8601Format()
                let reason = allCorrect ? "已全部答对，但今日奖励额度不足" : "未全部答对，本题奖励不发放"
                logEvent(category: "quiz", message: "\(reason)，进入冷却。")
                store.addUnlockAttempt(UnlockAttempt(id: 0, type: "quiz", subject: finishedSession.subject, difficulty: finishedSession.difficulty, success: false, rewardMinutes: 0, answeredAtUTC: Clock.utcNowText(), durationSeconds: 0, note: "答对 \(finishedSession.correctCount)/\(finishedSession.questionIDs.count) 题，\(reason)"))
                triggerEyeCareTip()
                saveRuntime()
                let message = allCorrect
                    ? "已全部答对，但今天没有可用奖励额度，请稍后重试。"
                    : "本套未全部答对，不能解锁；休息一分钟后再试。"
                return QuizAnswerResult(success: false, shouldRetry: false, moveNext: false, message: message, rewardMinutes: 0)
            }
        }

        if !isCorrect {
            logEvent(category: "quiz", message: "回答错误，继续下一题。")
        } else if runtime.quizBonusGrantedTodayMinutes + Double(runtime.activeQuizSession.earnedMinutes) >= Double(dailyQuizCapMinutes()) {
            logEvent(category: "quiz", message: "回答正确，但本次可用奖励已达上限，继续下一题。")
        } else {
            logEvent(category: "quiz", message: "回答正确，继续下一题。")
        }
        runtime.activeQuizSession.currentQuestionIndex += 1
        saveRuntime()
        let nextMsg = isCorrect ? "回答正确，继续下一题。" : "回答错误，继续下一题。"
        return QuizAnswerResult(success: isCorrect, shouldRetry: false, moveNext: true, message: nextMsg, rewardMinutes: earnedThisAnswer)
    }

    func gradeNumericValue(_ gradeBand: String) -> Double {
        switch gradeBand {
        case GradeBands.kindergarten: return 1
        case GradeBands.primaryLower: return 2
        case GradeBands.primaryUpper: return 4
        case GradeBands.juniorHigh: return 8
        case GradeBands.seniorHigh: return 11
        default: return 6
        }
    }

    func dailyQuizCapMinutes() -> Int {
        max(0, settings.timePolicy.dailyQuizCapMinutes)
    }

    func parentUnlock(password: String) -> (Bool, String) {
        let remainingToday = max(1, 1440 - Int(ceil(runtime.todayUsageMinutes)))
        return parentUnlock(password: password, minutes: remainingToday, exemptToday: true)
    }

    func parentUnlock(password: String, minutes: Int) -> (Bool, String) {
        parentUnlock(password: password, minutes: minutes, exemptToday: false)
    }

    private func parentUnlock(password: String, minutes: Int, exemptToday: Bool) -> (Bool, String) {
        guard SecurityUtil.verifyPassword(password, salt: settings.parentPasswordSalt, hash: settings.parentPasswordHash) else {
            logEvent(category: "security", message: "家长密码校验失败。")
            saveRuntime()
            return (false, "密码不正确。")
        }

        let safeMinutes = max(5, min(minutes, 1440))
        runtime.parentGrantedTodayMinutes += Double(safeMinutes)
        runtime.sessionAllowanceMinutes = runtime.currentSessionMinutes + Double(safeMinutes)
        unlock()
        let endOfToday = Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: Date()) ?? Date().addingTimeInterval(86_400)
        runtime.quietHoursOverrideUntilUTC = endOfToday.ISO8601Format()
        let reason = exemptToday ? "家长今日扩免" : "家长放行 \(safeMinutes) 分钟"
        store.addParentOverride(
            ParentOverride(
                id: 0,
                minutesGranted: safeMinutes,
                reason: reason,
                createdAtUTC: Clock.utcNowText()
            )
        )
        store.addAdminAuditLog(
            AdminAuditLog(
                id: 0,
                action: "admin_unlock",
                detail: reason,
                timestampUTC: Clock.utcNowText()
            )
        )
        logEvent(category: "unlock", message: "\(reason)，新增 \(safeMinutes) 分钟。")
        saveRuntime()
        let message = exemptToday ? "家长已验证，今天剩余时间不再限制。" : "家长已放行，本次增加 \(safeMinutes) 分钟可用时长。"
        return (true, message)
    }

    func adminAuditLogs(limit: Int = 50) -> [AdminAuditLog] {
        store.loadRecentAuditLogs(limit: limit)
    }

    func triggerEyeCareTip() {
        let availableTips = EyeCareTipsData.tips(for: settings.childProfile.gradeBand)
        let unseen = availableTips.filter { !eyeCareTipHistory.contains($0.text) }
        let tipPool = unseen.isEmpty ? availableTips : unseen
        if let tip = tipPool.randomElement() {
            currentEyeCareTip = tip
            eyeCareTipHistory.insert(tip.text)
            if eyeCareTipHistory.count > 10 {
                eyeCareTipHistory.removeAll()
            }
            showEyeCareTip = true
            logEvent(category: "eyecare", message: "展示护眼提示：\(tip.text)")
        }
    }

    func dismissEyeCareTip() {
        showEyeCareTip = false
        currentEyeCareTip = nil
    }

    func updateSettings(_ settings: AppSettings) {
        var updated = settings
        updated.allowedDifficulties = PolicyCatalog.allowedDifficulties(for: updated.childProfile.gradeBand)
        updated.unlockPacks = PolicyCatalog.unlockPacks()
        updated.updatedAtUTC = Clock.utcNowText()
        self.settings = updated
        store.saveSettings(updated)
        ensureRuntimeShape()
        logEvent(category: "settings", message: "家长端更新了规则配置。")
        saveRuntime()
    }

    func statusText() -> String {
        if runtime.isLocked {
            return isRestActive() ? "休息中" : "已锁定"
        }
        return "正常使用中"
    }

    func rulesSummary() -> String {
        "提醒 \(settings.timePolicy.reminderMinutes) 分钟 / 锁定 \(settings.timePolicy.sessionLimitMinutes) 分钟 / 每日上限 \(settings.timePolicy.dailyLimitMinutes) 分钟"
    }

    func todayUsageText() -> String {
        Clock.minutesText(runtime.todayUsageMinutes)
    }

    func currentSessionText() -> String {
        Clock.minutesText(runtime.currentSessionMinutes)
    }

    func sessionRemainingText() -> String {
        Clock.minutesText(max(0, runtime.sessionAllowanceMinutes - runtime.currentSessionMinutes))
    }

    func dailyRemainingText() -> String {
        Clock.minutesText(max(0, effectiveDailyLimitMinutes() - runtime.todayUsageMinutes))
    }

    func quizBonusText() -> String {
        Clock.minutesText(runtime.quizBonusGrantedTodayMinutes)
    }

    func lockMessage() -> String {
        runtime.lockMessage.isEmpty ? "当前未触发锁定。" : runtime.lockMessage
    }

    func heartbeat() {
        runtime.lastHeartbeatUTC = Clock.utcNowText()
        try? runtime.lastHeartbeatUTC.write(to: AppInfo.heartbeatURL, atomically: true, encoding: .utf8)
        try? "\(ProcessInfo.processInfo.processIdentifier)".write(to: AppInfo.pidURL, atomically: true, encoding: .utf8)
        saveRuntime()
    }

    private func detectDateRollover() {
        let today = Clock.todayKey()
        guard runtime.lastActiveDate != today else { return }

        runtime.lastActiveDate = today
        runtime.currentSessionMinutes = 0
        runtime.todayUsageMinutes = 0
        runtime.sessionAllowanceMinutes = Double(settings.timePolicy.sessionLimitMinutes)
        runtime.quizBonusGrantedTodayMinutes = 0
        runtime.parentGrantedTodayMinutes = 0
        runtime.quizUnlockSuccessCountToday = 0
        runtime.reminderShown = false
        runtime.cooldownEndsAtUTC = ""
        runtime.quietHoursOverrideUntilUTC = ""
        runtime.restEndsAtUTC = ""
        runtime.activeQuizSession = PolicyCatalog.defaultRuntime(settings: settings).activeQuizSession
        if runtime.isLocked && runtime.lockReason != LockReasons.quietHours {
            unlock()
        }
        logEvent(category: "system", message: "已切换到新的一天，今日计时已重置。")
    }

    private func detectTimeAnomaly(elapsedMinutes: Double) {
        if elapsedMinutes > 30 {
            logEvent(category: "anomaly", message: "检测到异常时间跨度：\(String(format: "%.1f", elapsedMinutes)) 分钟。")
        }
    }

    private func completeRestUnlock() {
        runtime.restEndsAtUTC = ""
        runtime.currentSessionMinutes = 0
        runtime.sessionAllowanceMinutes = Double(settings.timePolicy.sessionLimitMinutes)
        unlock()
        saveRuntime()
        logEvent(category: "rest", message: "休息结束，已恢复使用。")
    }

    private func lock(reason: String, message: String) {
        if !runtime.isLocked {
            UserAnalytics(store: store, engine: self).logSessionEnd(startTime: Date(), quizUsed: false, isAdminOverride: false)
        }
        runtime.isLocked = true
        runtime.lockReason = reason
        runtime.lockMessage = message
        logEvent(category: "lock", message: "\(reason) -> \(message)")
    }

    private func unlock() {
        runtime.isLocked = false
        runtime.lockReason = LockReasons.none
        runtime.lockMessage = ""
        runtime.restEndsAtUTC = ""
        runtime.cooldownEndsAtUTC = ""
        runtime.quietHoursOverrideUntilUTC = ""
        runtime.reminderShown = false
    }

    private func isQuietHoursOverrideActive() -> Bool {
        guard let end = Clock.parseUTC(runtime.quietHoursOverrideUntilUTC) else { return false }
        return end > Date()
    }

    private func isWithinQuietHours() -> Bool {
        guard let start = timeComponents(settings.timePolicy.quietHoursStart),
              let end = timeComponents(settings.timePolicy.quietHoursEnd)
        else { return false }

        let now = Calendar.current.dateComponents([.hour, .minute], from: Date())
        let nowMinutes = (now.hour ?? 0) * 60 + (now.minute ?? 0)
        let startMinutes = start.hour * 60 + start.minute
        let endMinutes = end.hour * 60 + end.minute

        if startMinutes == endMinutes { return true }
        if startMinutes < endMinutes {
            return nowMinutes >= startMinutes && nowMinutes < endMinutes
        }
        return nowMinutes >= startMinutes || nowMinutes < endMinutes
    }

    private func timeComponents(_ value: String) -> (hour: Int, minute: Int)? {
        let parts = value.split(separator: ":")
        guard parts.count == 2,
              let hour = Int(parts[0]),
              let minute = Int(parts[1])
        else { return nil }
        return (hour, minute)
    }

    private func effectiveDailyLimitMinutes() -> Double {
        Double(settings.timePolicy.dailyLimitMinutes) + runtime.quizBonusGrantedTodayMinutes + runtime.parentGrantedTodayMinutes
    }

    private func unlockPackDisabledReason(_ difficulty: String) -> String {
        guard let pack = settings.unlockPacks[difficulty] else { return "恢复包不存在。" }
        if runtime.quizUnlockSuccessCountToday >= settings.timePolicy.maxQuizUnlocksPerDay {
            return "今天的答题恢复次数已经用完。"
        }
        if runtime.quizBonusGrantedTodayMinutes >= Double(dailyQuizCapMinutes()) {
            return "今天通过答题恢复的总时长已经达到上限。"
        }
        let fullPackReward = pack.questionCount * pack.rewardMinutes
        if runtime.quizBonusGrantedTodayMinutes + Double(fullPackReward) > Double(dailyQuizCapMinutes()) {
            return "这个恢复包会超过今天的奖励上限。"
        }
        return ""
    }

    private func ensureRuntimeShape() {
        runtime.sessionAllowanceMinutes = max(runtime.sessionAllowanceMinutes, Double(settings.timePolicy.sessionLimitMinutes))
    }

    private func saveRuntime() {
        store.saveRuntime(runtime)
    }

    private func logEvent(category: String, message: String) {
        let event = UsageEvent(id: 0, category: category, timestampUTC: Clock.utcNowText(), payload: message)
        store.addUsageEvent(event)
        Logger.info("\(category): \(message)")
    }
}
