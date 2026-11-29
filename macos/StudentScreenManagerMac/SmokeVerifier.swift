import Foundation

enum SmokeVerifier {
    static func run() -> Int32 {
        let tmpURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("ssm-smoke-\(UUID().uuidString).db")
        defer { try? FileManager.default.removeItem(at: tmpURL) }
        let store = SQLiteStore(databaseURL: tmpURL)
        let engine = GuardianEngine(store: store)
        var failures: [String] = []

        // Disable quiet hours and set high bonus cap for testing
        var testSettings = engine.settings
        testSettings.timePolicy.quietHoursStart = "00:00"
        testSettings.timePolicy.quietHoursEnd = "00:01"
        testSettings.timePolicy.dailyQuizCapMinutes = 999
        engine.updateSettings(testSettings)
        var rt = engine.runtime
        rt.quizBonusGrantedTodayMinutes = 0
        rt.quizUnlockSuccessCountToday = 0
        engine.runtime = rt

        // --- Test 0: engine loads ---
        if engine.settings.enabledSubjects.isEmpty {
            failures.append("engine.settings.empty")
        }
        if engine.currentQuizQuestion() != nil {
            failures.append("engine.initialQuizShouldBeNil")
        }

        // --- Test 0.5: imported question bank integrity and coverage ---
        let questionBank = store.loadQuestions()
        let importedQuestions = questionBank.filter { $0.reviewStatus == "imported" }
        if QuestionSeedBank.importedQuestionCount <= 0 {
            failures.append("questionBank.resourceNotLoaded")
        }
        if importedQuestions.count != QuestionSeedBank.importedQuestionCount {
            failures.append("questionBank.importedCountMismatch: \(importedQuestions.count) != \(QuestionSeedBank.importedQuestionCount)")
        }
        if Set(questionBank.map(\.id)).count != questionBank.count {
            failures.append("questionBank.duplicateIDs")
        }
        for question in questionBank {
            if question.options.count < 2 || question.answerIndex < 0 || question.answerIndex >= question.options.count {
                failures.append("questionBank.invalidQuestion: \(question.id)")
                break
            }
        }
        for gradeBand in [GradeBands.primaryLower, GradeBands.primaryUpper] {
            for subject in Subjects.all {
                for difficulty in PolicyCatalog.allowedDifficulties(for: gradeBand) {
                    let hasCoverage = importedQuestions.contains {
                        $0.gradeBand == gradeBand && $0.subject == subject && $0.difficulty == difficulty
                    }
                    if !hasCoverage {
                        failures.append("questionBank.missingCoverage: \(gradeBand)/\(subject)/\(difficulty)")
                    }
                }
            }
        }

        // --- Test 1: manual lock ---
        engine.manualLock()
        if !engine.runtime.isLocked {
            failures.append("manualLock.failed")
        }
        if engine.runtime.lockReason != LockReasons.manual {
            failures.append("manualLock.reason=\(engine.runtime.lockReason)")
        }
        engine.autoStartQuizIfNeeded()
        if !engine.runtime.activeQuizSession.isActive {
            failures.append("quiz.autoStartFailed")
        }

        // --- Test 2: parent unlock ---
        let (parentOK, parentMsg) = engine.parentUnlock(password: "1234")
        if !parentOK {
            failures.append("parentUnlock.failed: \(parentMsg)")
        }
        if engine.runtime.isLocked {
            failures.append("parentUnlock.stillLocked")
        }
        if let overrideEnd = Clock.parseUTC(engine.runtime.quietHoursOverrideUntilUTC), overrideEnd <= Date() {
            failures.append("parentUnlock.quietHoursOverrideExpired")
        }
        if engine.runtime.quietHoursOverrideUntilUTC.isEmpty {
            failures.append("parentUnlock.quietHoursOverrideMissing")
        }
        if engine.runtime.parentGrantedTodayMinutes < 1 {
            failures.append("parentUnlock.todayExemptionMissing")
        }

        // --- Test 2.5: settings persist across engine reloads ---
        var persistedSettings = engine.settings
        persistedSettings.childProfile.childName = "配置保存测试"
        persistedSettings.timePolicy.dailyLimitMinutes = 123
        engine.updateSettings(persistedSettings)
        let reloadedEngine = GuardianEngine(store: store)
        if reloadedEngine.settings.childProfile.childName != "配置保存测试" {
            failures.append("settings.childNameNotPersisted")
        }
        if reloadedEngine.settings.timePolicy.dailyLimitMinutes != 123 {
            failures.append("settings.dailyLimitNotPersisted")
        }

        // --- Test 3: quiz unlock (correct answer) ---
        engine.manualLock()
        let quizSubject = Subjects.math
        let quizDifficulty = Difficulties.easy

        let quizStartErr = engine.startQuiz(subject: quizSubject, difficulty: quizDifficulty)
        if !quizStartErr.isEmpty {
            failures.append("quiz.start: \(quizStartErr)")
        }

        guard let q = engine.currentQuizQuestion() else {
            failures.append("quiz.noQuestion")
            return finish(failures: failures)
        }
        if q.subject != quizSubject || q.difficulty != quizDifficulty {
            failures.append("quiz.questionMismatch: \(q.subject)/\(q.difficulty)")
        }
        if q.reviewStatus != "imported" {
            failures.append("quiz.importedQuestionNotSelected: \(q.reviewStatus)")
        }
        if q.answerIndex < 0 || q.answerIndex >= q.options.count {
            failures.append("quiz.invalidAnswerIndex: \(q.answerIndex)")
        }

        let correctIndex = q.answerIndex
        let result1 = engine.submitQuizAnswer(correctIndex)
        if !result1.success {
            failures.append("quiz.correctAnswerFailed: \(result1.message)")
        }
        if !result1.moveNext {
            failures.append("quiz.shouldMoveNextWithFiveQuestions")
        }
        if !engine.runtime.isLocked {
            failures.append("quiz.shouldStayLockedUntilQuizComplete")
        }

        // Answer the remaining questions correctly to complete the quiz
        var totalReward = result1.rewardMinutes
        while engine.runtime.activeQuizSession.isActive {
            guard let next = engine.currentQuizQuestion() else {
                failures.append("quiz.missingQuestion")
                break
            }
            let r = engine.submitQuizAnswer(next.answerIndex)
            totalReward = r.rewardMinutes
            if !r.moveNext { break }
        }
        if engine.runtime.isLocked {
            failures.append("quiz.stillLockedAfterPass")
        }
        if totalReward <= 0 {
            failures.append("quiz.rewardNotGiven: \(totalReward)")
        }
        if totalReward != 10 {
            failures.append("quiz.expectedTenMinuteReward: \(totalReward)")
        }
        if engine.runtime.quizUnlockSuccessCountToday != 1 {
            failures.append("quiz.successCount!=1: \(engine.runtime.quizUnlockSuccessCountToday)")
        }
        if engine.runtime.activeQuizSession.isActive || engine.runtime.activeQuizSession.earnedMinutes != 10 {
            failures.append("quiz.completionStatsLost")
        }
        if let latestAttempt = store.loadRecentAttempts(limit: 1).first {
            if !latestAttempt.success || latestAttempt.rewardMinutes != 10 || latestAttempt.subject != quizSubject || latestAttempt.difficulty != quizDifficulty {
                failures.append("quiz.auditAttemptInvalid")
            }
        } else {
            failures.append("quiz.auditAttemptMissing")
        }

        // --- Test 4: quiz failure (wrong answers, exhaust retries) ---
        // Reset bonus to avoid cap interference
        var rt4 = engine.runtime
        rt4.quizBonusGrantedTodayMinutes = 0
        rt4.quizUnlockSuccessCountToday = 0
        engine.runtime = rt4
        let bonusBefore = engine.runtime.quizBonusGrantedTodayMinutes
        engine.manualLock()
        let failSubject = Subjects.english
        let failDifficulty = Difficulties.medium

        let failStartErr = engine.startQuiz(subject: failSubject, difficulty: failDifficulty)
        if !failStartErr.isEmpty {
            failures.append("quizFail.start: \(failStartErr)")
        }

        guard let failQ = engine.currentQuizQuestion() else {
            failures.append("quizFail.noQuestion")
            return finish(failures: failures)
        }

        // Pick a wrong index for each question dynamically
        func wrongAnswer(for q: QuestionItem) -> Int {
            (q.answerIndex + 1) % q.options.count
        }

        let wrongResult1 = engine.submitQuizAnswer(wrongAnswer(for: failQ))
        if wrongResult1.success {
            failures.append("quizFail.wrong1ShouldNotSucceed")
        }
        if !wrongResult1.moveNext {
            failures.append("quizFail.shouldMoveToNextAfterWrong")
        }
        if !engine.runtime.isLocked {
            failures.append("quizFail.shouldStayLockedAfterWrong1")
        }

        // Answer the remaining questions wrong until the quiz ends
        while engine.runtime.activeQuizSession.isActive {
            guard let nextWrong = engine.currentQuizQuestion() else {
                failures.append("quizFail.missingQuestion")
                break
            }
            let r = engine.submitQuizAnswer(wrongAnswer(for: nextWrong))
            if !r.moveNext { break }
        }

        if engine.runtime.activeQuizSession.isActive {
            failures.append("quizFail.quizShouldBeInactive")
        }
        if !engine.runtime.isLocked {
            failures.append("quizFail.shouldStayLockedAfterFail")
        }
        if !engine.isCooldownActive() {
            failures.append("quizFail.shouldHaveCooldown")
        }
        if !engine.showEyeCareTip {
            failures.append("quizFail.shouldShowEyeCare")
        }
        if engine.runtime.quizBonusGrantedTodayMinutes != bonusBefore {
            failures.append("quizFail.bonusShouldNotIncrease: \(engine.runtime.quizBonusGrantedTodayMinutes) != \(bonusBefore)")
        }

        // --- Test 4.5: partial answers must not unlock or grant time ---
        engine.autoStartQuizIfNeeded()
        if engine.runtime.activeQuizSession.isActive {
            failures.append("quizFail.autoStartBypassedCooldown")
        }
        engine.runtime.cooldownEndsAtUTC = ""
        let successCountBeforePartial = engine.runtime.quizUnlockSuccessCountToday
        let partialStartErr = engine.startQuiz(subject: Subjects.english, difficulty: Difficulties.easy)
        if !partialStartErr.isEmpty {
            failures.append("quizPartial.start: \(partialStartErr)")
        }
        guard let partialFirst = engine.currentQuizQuestion() else {
            failures.append("quizPartial.noQuestion")
            return finish(failures: failures)
        }
        let partialFirstResult = engine.submitQuizAnswer(partialFirst.answerIndex)
        if partialFirstResult.rewardMinutes <= 0 || engine.runtime.activeQuizSession.earnedMinutes <= 0 {
            failures.append("quizPartial.pendingRewardMissing")
        }
        if engine.runtime.quizBonusGrantedTodayMinutes != bonusBefore {
            failures.append("quizPartial.rewardConfirmedBeforeCompletion")
        }
        while engine.runtime.activeQuizSession.isActive {
            guard let partialNext = engine.currentQuizQuestion() else {
                failures.append("quizPartial.missingQuestion")
                break
            }
            let result = engine.submitQuizAnswer((partialNext.answerIndex + 1) % partialNext.options.count)
            if result.moveNext { continue }
            if result.success || result.rewardMinutes != 0 {
                failures.append("quizPartial.reportedSuccess")
            }
            break
        }
        if !engine.runtime.isLocked {
            failures.append("quizPartial.shouldStayLocked")
        }
        if engine.runtime.quizBonusGrantedTodayMinutes != bonusBefore {
            failures.append("quizPartial.bonusShouldNotIncrease: \(engine.runtime.quizBonusGrantedTodayMinutes) != \(bonusBefore)")
        }
        if engine.runtime.activeQuizSession.earnedMinutes != 0 {
            failures.append("quizPartial.pendingRewardNotDiscarded")
        }
        if engine.runtime.quizUnlockSuccessCountToday != successCountBeforePartial {
            failures.append("quizPartial.successCountIncreased")
        }
        if !engine.isCooldownActive() {
            failures.append("quizPartial.cooldownMissing")
        }
        if let latestAttempt = store.loadRecentAttempts(limit: 1).first {
            if latestAttempt.success || latestAttempt.rewardMinutes != 0 || latestAttempt.subject != Subjects.english || latestAttempt.difficulty != Difficulties.easy {
                failures.append("quizPartial.auditAttemptInvalid")
            }
        } else {
            failures.append("quizPartial.auditAttemptMissing")
        }

        // --- Test 5: bonus cap ---
        if engine.runtime.quizBonusGrantedTodayMinutes > Double(engine.settings.timePolicy.dailyQuizCapMinutes) {
            failures.append("bonusCap.exceeded")
        }

        // --- Test 6: daily quiz cap enforcement (cap=2, 3 successful easy quizzes) ---
        var capRt = engine.runtime
        capRt.quizBonusGrantedTodayMinutes = 0
        capRt.quizUnlockSuccessCountToday = 0
        capRt.cooldownEndsAtUTC = ""
        engine.runtime = capRt

        var capSettings = engine.settings
        capSettings.timePolicy.dailyQuizCapMinutes = 2
        capSettings.timePolicy.maxQuizUnlocksPerDay = 10
        engine.updateSettings(capSettings)

        for i in 0..<3 {
            engine.manualLock()
            engine.runtime.cooldownEndsAtUTC = ""
            let capStartErr = engine.startQuiz(subject: Subjects.math, difficulty: Difficulties.easy, force: true)
            guard capStartErr.isEmpty, engine.currentQuizQuestion() != nil else {
                failures.append("dailyCap.start\(i): \(capStartErr)")
                break
            }
            while engine.runtime.activeQuizSession.isActive {
                guard let capQ = engine.currentQuizQuestion() else { break }
                let r = engine.submitQuizAnswer(capQ.answerIndex)
                if !r.moveNext { break }
            }
        }
        if engine.runtime.quizBonusGrantedTodayMinutes != 2 {
            failures.append("dailyCap.notEnforced: \(engine.runtime.quizBonusGrantedTodayMinutes) != 2")
        }
        engine.runtime.cooldownEndsAtUTC = ""
        engine.autoStartQuizIfNeeded()
        if engine.runtime.activeQuizSession.isActive {
            failures.append("dailyCap.autoStartBypassedCap")
        }
        engine.runtime.quizBonusGrantedTodayMinutes = 1
        engine.autoStartQuizIfNeeded()
        if engine.runtime.activeQuizSession.isActive {
            failures.append("dailyCap.autoStartAllowedIncompletePackReward")
        }

        // --- Test 6.5: automatic quizzes respect quiet hours ---
        let quietAutoURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("ssm-quiet-auto-\(UUID().uuidString).db")
        defer { try? FileManager.default.removeItem(at: quietAutoURL) }
        let quietAutoEngine = GuardianEngine(store: SQLiteStore(databaseURL: quietAutoURL))
        var quietAutoSettings = quietAutoEngine.settings
        quietAutoSettings.timePolicy.quietHoursStart = "00:00"
        quietAutoSettings.timePolicy.quietHoursEnd = "00:00"
        quietAutoEngine.updateSettings(quietAutoSettings)
        quietAutoEngine.manualLock()
        quietAutoEngine.autoStartQuizIfNeeded()
        if quietAutoEngine.runtime.activeQuizSession.isActive {
            failures.append("quietHours.autoStartBypassedQuietHours")
        }

        // --- Test 7: stale persisted unlockPacks are reconciled on load ---
        let migURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("ssm-mig-\(UUID().uuidString).db")
        defer { try? FileManager.default.removeItem(at: migURL) }
        let migStore = SQLiteStore(databaseURL: migURL)
        migStore.initialize()
        var staleSettings = PolicyCatalog.defaultSettings()
        staleSettings.unlockPacks[Difficulties.easy] = UnlockPack(difficulty: Difficulties.easy, questionCount: 1, hintsEnabled: true, retriesPerQuestion: 1, rewardMinutes: 15)
        migStore.saveSettings(staleSettings)
        let migEngine = GuardianEngine(store: migStore)
        if let migrated = migEngine.settings.unlockPacks[Difficulties.easy] {
            if migrated.questionCount != 5 || migrated.rewardMinutes != 2 {
                failures.append("migration.unlockPacksNotReconciled: \(migrated.questionCount)/\(migrated.rewardMinutes)")
            }
        } else {
            failures.append("migration.easyPackMissing")
        }

        // --- Test 8: parent unlock overrides quiet hours for today ---
        let quietURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("ssm-quiet-\(UUID().uuidString).db")
        defer { try? FileManager.default.removeItem(at: quietURL) }
        let quietEngine = GuardianEngine(store: SQLiteStore(databaseURL: quietURL))
        var quietSettings = quietEngine.settings
        quietSettings.timePolicy.quietHoursStart = "00:00"
        quietSettings.timePolicy.quietHoursEnd = "00:00"
        quietEngine.updateSettings(quietSettings)
        quietEngine.manualLock()
        let (quietUnlockOK, _) = quietEngine.parentUnlock(password: "1234")
        quietEngine.tick(elapsedMinutes: 0)
        if !quietUnlockOK {
            failures.append("quietHours.parentUnlockFailed")
        }
        if quietEngine.runtime.isLocked {
            failures.append("quietHours.relockedAfterParentUnlock")
        }

        return finish(failures: failures)
    }

    private static func finish(failures: [String]) -> Int32 {
        let output = """
        failures=\(failures.isEmpty ? "none" : failures.joined(separator: ", "))
        totalFailures=\(failures.count)
        """
        try? output.write(to: AppInfo.runtimeDirectory.appendingPathComponent("smoke-result.txt"), atomically: true, encoding: .utf8)
        if !failures.isEmpty {
            fputs("SMOKE FAILURES:\n", stderr)
            for f in failures {
                fputs("  - \(f)\n", stderr)
            }
        } else {
            fputs("SMOKE PASSED\n", stderr)
        }
        return failures.isEmpty ? 0 : 1
    }
}
