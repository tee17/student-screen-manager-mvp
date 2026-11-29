import Combine
import SwiftUI

struct LockShellView: View {
    @ObservedObject var engine: GuardianEngine
    let onStateChange: () -> Void

    @State private var parentPassword = ""
    @State private var banner: BannerMessage?
    @State private var frozenQuestion: QuestionItem?
    @State private var currentTime = Date()
    @State private var answerFeedback: (selectedIndex: Int, correctIndex: Int, isCorrect: Bool)? = nil
    @State private var comboCount = 0
    @State private var bestCombo = 0
    @State private var confettiTrigger = 0
    @State private var wrongShakeCount = 0
    @State private var completionStats: QuizCompletionStats?
    @AppStorage("quizSoundEnabled") private var soundEnabled = true
    @AppStorage("quizAnimationsEnabled") private var animationsEnabled = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let timeFormat: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()
    private let dateFormat: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "M月d日 EEEE"
        f.locale = Locale(identifier: "zh_CN")
        return f
    }()
    private let timeTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geo in
            ZStack {
                background

                let maxW = min(geo.size.width - 80, 620)

                VStack(spacing: 0) {
                    Spacer(minLength: DS.Spacing.md)

                    clockHeader

                    Spacer().frame(height: DS.Spacing.lg)

                    statusCard(maxW: maxW)

                    Spacer().frame(height: DS.Spacing.md)

                    if let question = displayedQuestion {
                        quizCard(question: question, maxW: maxW)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else {
                        restCard(maxW: maxW)
                            .transition(.opacity)
                    }

                    Spacer(minLength: DS.Spacing.md)

                    parentCard(maxW: maxW)

                    Spacer(minLength: DS.Spacing.md)
                }
                .padding(.horizontal, DS.Spacing.xxxl)
                .padding(.vertical, DS.Spacing.lg)
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .overlay(alignment: .top) {
                VStack(spacing: DS.Spacing.xs) {
                    if let banner {
                        bannerView(banner)
                    }
                    if engine.showEyeCareTip, let tip = engine.currentEyeCareTip {
                        bannerView(BannerMessage(text: tip.text, tone: .info))
                    }
                }
                .frame(maxWidth: 560)
                .padding(.horizontal, DS.Spacing.xxxl)
                .padding(.top, DS.Spacing.lg)
                .animation(.spring(response: 0.35, dampingFraction: 0.8), value: banner)
                .animation(.easeInOut(duration: 0.25), value: engine.showEyeCareTip)
            }
            .onChange(of: engine.showEyeCareTip) { _, shown in
                guard shown else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                    engine.dismissEyeCareTip()
                }
            }
            .onAppear {
                if engine.canStartRest() {
                    _ = engine.startRestUnlock()
                }
                engine.autoStartQuizIfNeeded()
            }
            .onChange(of: engine.runtime.activeQuizSession.questionIDs) { _, _ in
                comboCount = 0
                bestCombo = 0
            }
        }
    }

    // MARK: - Background

    private var background: some View {
        LinearGradient(
            colors: [DS.Color.bgTop, DS.Color.bgMid, DS.Color.bgBot],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
        .overlay(
            ZStack {
                Circle()
                    .fill(DS.Color.primaryLight.opacity(0.18))
                    .frame(width: 320, height: 320)
                    .blur(radius: 40)
                    .offset(x: -240, y: -260)
                Circle()
                    .fill(DS.Color.accentLight.opacity(0.20))
                    .frame(width: 300, height: 300)
                    .blur(radius: 50)
                    .offset(x: 260, y: 240)
                Circle()
                    .fill(DS.Color.success.opacity(0.14))
                    .frame(width: 260, height: 260)
                    .blur(radius: 50)
                    .offset(x: 220, y: -280)
            }
            .ignoresSafeArea()
        )
    }

    // MARK: - Clock Header

    private var clockHeader: some View {
        VStack(spacing: DS.Spacing.xxs) {
            Text(timeFormat.string(from: currentTime))
                .font(.system(size: 64, weight: .heavy, design: .rounded))
                .foregroundStyle(DS.Color.textPrimary)
                .monospacedDigit()
                .onReceive(timeTimer) { _ in currentTime = Date() }
            Text(dateFormat.string(from: currentTime))
                .font(.rounded(18, weight: .semibold))
                .foregroundStyle(DS.Color.textSecondary)
        }
    }

    // MARK: - Status Card

    private func statusCard(maxW: CGFloat) -> some View {
        HStack(spacing: DS.Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: DS.Radius.md)
                    .fill(DS.Color.primary.opacity(0.14))
                    .frame(width: 56, height: 56)
                Image(systemName: engine.isRestActive() ? "cup.and.saucer.fill" : "lock.shield.fill")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(DS.Color.primary)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(engine.isRestActive() ? "休息一下" : "该休息啦")
                    .font(.rounded(22, weight: .heavy))
                    .foregroundStyle(DS.Color.textPrimary)
                Text(engine.lockMessage())
                    .font(.rounded(14, weight: .medium))
                    .foregroundStyle(DS.Color.textSecondary)
                    .lineLimit(2)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                Text(restOrCooldownValue())
                    .font(.rounded(24, weight: .heavy))
                    .foregroundStyle(engine.isRestActive() ? DS.Color.success : DS.Color.primary)
                    .monospacedDigit()
                Text(restOrCooldownLabel())
                    .font(.rounded(12, weight: .medium))
                    .foregroundStyle(DS.Color.textSecondary)
            }
        }
        .padding(DS.Spacing.md)
        .clayCard(cornerRadius: DS.Radius.lg)
        .frame(maxWidth: maxW)
    }

    // MARK: - Quiz Card

    private func quizCard(question: QuestionItem, maxW: CGFloat) -> some View {
        let session = engine.runtime.activeQuizSession
        let total = session.questionIDs.count
        let current = session.currentQuestionIndex

        return ZStack {
            VStack(alignment: .leading, spacing: DS.Spacing.md) {
            // Reward and encouragement banner
            HStack(spacing: DS.Spacing.sm) {
                Image(systemName: comboCount >= 3 ? "bolt.heart.fill" : "sparkles")
                    .font(.system(size: 25, weight: .bold))
                    .foregroundStyle(comboCount >= 3 ? DS.Color.error : DS.Color.accent)

                VStack(alignment: .leading, spacing: 1) {
                    Text(comboCount >= 3 ? "连击状态，火力全开！" : "全部答对，赢取使用时间")
                        .font(.rounded(16, weight: .bold))
                        .foregroundStyle(DS.Color.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text(comboCount >= 3 ? "保持节奏，继续冲！" : (comboCount == 1 ? "答对啦，继续加油！" : "本套全对后发放奖励"))
                        .font(.rounded(12, weight: .semibold))
                        .foregroundStyle(DS.Color.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }

                Spacer(minLength: 2)

                if comboCount >= 2 {
                    ComboBadge(count: comboCount)
                }

                Button {
                    soundEnabled.toggle()
                } label: {
                    Image(systemName: soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(DS.Color.textSecondary)
                        .frame(width: 28, height: 28)
                        .background(DS.Color.clay.opacity(0.75))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .help(soundEnabled ? "关闭答题音效" : "开启答题音效")
                .accessibilityLabel(soundEnabled ? "关闭答题音效" : "开启答题音效")

                HStack(spacing: 5) {
                    Image(systemName: "clock.fill")
                        .font(.system(size: 14, weight: .bold))
                    Text("已得 \(session.earnedMinutes) 分")
                        .font(.rounded(15, weight: .heavy))
                        .monospacedDigit()
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule().fill(
                        LinearGradient(
                            colors: [DS.Color.accent, DS.Color.accentLight],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                )
                .scaleEffect(session.earnedMinutes > 0 ? 1.0 : 0.96)
                .animation(.spring(response: 0.35, dampingFraction: 0.65), value: session.earnedMinutes)
            }
            .padding(DS.Spacing.sm)
            .background(DS.Color.accent.opacity(0.10))
            .cornerRadius(DS.Radius.md)

            // Progress
            VStack(spacing: DS.Spacing.xs) {
                HStack {
                    Text("第 \(current + 1) 题 / 共 \(total) 题")
                        .font(.rounded(14, weight: .bold))
                        .foregroundStyle(DS.Color.textSecondary)
                    Spacer()
                    Text("答对 \(session.correctCount) 题")
                        .font(.rounded(14, weight: .bold))
                        .foregroundStyle(DS.Color.success)
                }
                QuizProgressStrip(current: current, total: total)
            }

            // Question prompt
            Text(question.prompt)
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(DS.Color.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, DS.Spacing.xxs)

            // Hint
            if !question.hint.isEmpty {
                HStack(spacing: DS.Spacing.xs) {
                    Image(systemName: "lightbulb.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(DS.Color.accent)
                    Text(question.hint)
                        .font(.rounded(15, weight: .semibold))
                        .foregroundStyle(DS.Color.textPrimary)
                }
                .padding(DS.Spacing.sm)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(DS.Color.accent.opacity(0.14))
                .cornerRadius(DS.Radius.sm)
            }

            // Options
            VStack(spacing: DS.Spacing.sm) {
                ForEach(Array(question.options.enumerated()), id: \.offset) { index, option in
                Button(action: {
                    guard answerFeedback == nil else { return }
                    frozenQuestion = question
                    let correctIdx = question.answerIndex
                    let isCorrect = index == correctIdx
                    let result = engine.submitQuizAnswer(index)
                    let completed = !result.moveNext

                    if isCorrect {
                        comboCount += 1
                        bestCombo = max(bestCombo, comboCount)
                        if animationsEnabled && !reduceMotion {
                            confettiTrigger += 1
                        }
                        QuizSoundPlayer.play(.correct, enabled: soundEnabled)
                    } else {
                        comboCount = 0
                        if animationsEnabled && !reduceMotion {
                            withAnimation(.linear(duration: 0.32)) {
                                wrongShakeCount += 1
                            }
                        }
                        QuizSoundPlayer.play(.wrong, enabled: soundEnabled)
                    }

                    let finishedSession = engine.runtime.activeQuizSession
                    if completed {
                        completionStats = QuizCompletionStats(
                            success: result.success,
                            earnedMinutes: finishedSession.earnedMinutes,
                            correctCount: finishedSession.correctCount,
                            total: finishedSession.questionIDs.count,
                            bestCombo: bestCombo
                        )
                        if result.success {
                            QuizSoundPlayer.play(.complete, enabled: soundEnabled)
                            if animationsEnabled && !reduceMotion {
                                confettiTrigger += 1
                            }
                        }
                    }

                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        answerFeedback = (index, correctIdx, isCorrect)
                        if completed {
                            banner = nil
                        } else if isCorrect {
                            let cheer = comboCount >= 3 ? "\(comboCount) 连对！火力全开" : ["漂亮！", "太棒了！", "答对啦！", "真有你的！"][comboCount % 4]
                            banner = BannerMessage(
                                text: result.rewardMinutes > 0 ? "\(cheer) +\(result.rewardMinutes) 分钟" : "\(cheer) 今日奖励已达上限",
                                tone: .success
                            )
                        } else {
                            banner = BannerMessage(text: "没关系，下一题追回来！", tone: .warn)
                        }
                    }

                    let delay: Double = completed ? 1.8 : 0.9
                    DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            answerFeedback = nil
                            frozenQuestion = nil
                            banner = nil
                            completionStats = nil
                        }
                        if completed {
                            onStateChange()
                        }
                    }
                }) {
                    optionRow(index: index, option: option)
                }
                .buttonStyle(ClayOptionButtonStyle(feedback: optionFeedback(for: index)))
                .disabled(answerFeedback != nil)
                }
            }
            .modifier(ShakeEffect(shakeCount: CGFloat(wrongShakeCount)))
            }
            .id(question.id)

            if animationsEnabled && !reduceMotion && confettiTrigger > 0 {
                ConfettiBurst(trigger: confettiTrigger)
                    .transition(.opacity)
            }

            if let stats = completionStats {
                QuizCompletionOverlay(stats: stats)
                    .transition(.opacity)
            }
        }
        .padding(DS.Spacing.lg)
        .clayCard(cornerRadius: DS.Radius.xl)
        .frame(maxWidth: maxW)
        .transition(.scale.combined(with: .opacity))
    }

    private func optionRow(index: Int, option: String) -> some View {
        HStack(spacing: DS.Spacing.md) {
            ZStack {
                Circle()
                    .fill(badgeFill(index: index))
                    .frame(width: 38, height: 38)
                if let fb = answerFeedback {
                    if index == fb.correctIndex || (index == fb.selectedIndex && fb.isCorrect) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 18, weight: .heavy))
                            .foregroundStyle(.white)
                    } else if index == fb.selectedIndex {
                        Image(systemName: "xmark")
                            .font(.system(size: 18, weight: .heavy))
                            .foregroundStyle(.white)
                    } else {
                        Text("\(index + 1)")
                            .font(.rounded(18, weight: .heavy))
                            .foregroundStyle(DS.Color.primary)
                    }
                } else {
                    Text("\(index + 1)")
                        .font(.rounded(18, weight: .heavy))
                        .foregroundStyle(DS.Color.primary)
                }
            }

            Text(option)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(DS.Color.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, DS.Spacing.md)
        .padding(.vertical, DS.Spacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func badgeFill(index: Int) -> Color {
        guard let fb = answerFeedback else { return DS.Color.primary.opacity(0.14) }
        if index == fb.correctIndex || (index == fb.selectedIndex && fb.isCorrect) { return DS.Color.success }
        if index == fb.selectedIndex { return DS.Color.error }
        return DS.Color.clayBorder.opacity(0.5)
    }

    private func optionFeedback(for index: Int) -> OptionFeedback {
        guard let fb = answerFeedback else { return .none }
        if index == fb.correctIndex || (index == fb.selectedIndex && fb.isCorrect) { return .correct }
        if index == fb.selectedIndex { return .wrong }
        return .dimmed
    }

    // MARK: - Rest Card

    private func restCard(maxW: CGFloat) -> some View {
        VStack(spacing: DS.Spacing.md) {
            Image(systemName: "cup.and.saucer.fill")
                .font(.system(size: 44, weight: .bold))
                .foregroundStyle(DS.Color.accent)

            Text("让眼睛歇一会儿吧～")
                .font(.rounded(22, weight: .heavy))
                .foregroundStyle(DS.Color.textPrimary)

            Text("休息时间结束后就能继续啦")
                .font(.rounded(15, weight: .medium))
                .foregroundStyle(DS.Color.textSecondary)

            Text(engine.isRestActive() ? Clock.countdownText(engine.remainingRestSeconds()) : "休息中")
                .font(.system(size: 40, weight: .heavy, design: .rounded))
                .foregroundStyle(DS.Color.accent)
                .monospacedDigit()
        }
        .padding(DS.Spacing.xl)
        .frame(maxWidth: maxW)
        .clayCard(cornerRadius: DS.Radius.xl)
    }

    // MARK: - Parent Card

    private func parentCard(maxW: CGFloat) -> some View {
        HStack(spacing: DS.Spacing.md) {
            Image(systemName: "person.fill.badge.key")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(DS.Color.primary)

            Text("找家长")
                .font(.rounded(17, weight: .bold))
                .foregroundStyle(DS.Color.textPrimary)

            Spacer()

            SecureField("输入密码", text: $parentPassword)
                .textFieldStyle(.plain)
                .font(.rounded(15, weight: .medium))
                .padding(.horizontal, DS.Spacing.sm)
                .padding(.vertical, DS.Spacing.xs)
                .frame(width: 200)
                .background(DS.Color.clayPressed)
                .cornerRadius(DS.Radius.sm)
                .overlay(RoundedRectangle(cornerRadius: DS.Radius.sm).stroke(DS.Color.clayBorder, lineWidth: DS.Border.thin))
                .foregroundStyle(DS.Color.textPrimary)
                .tint(DS.Color.primary)
                .onSubmit {
                    let result = engine.parentUnlock(password: parentPassword)
                    if result.0 {
                        parentPassword = ""
                        onStateChange()
                    } else {
                        let message = result.1
                        withAnimation { banner = BannerMessage(text: message, tone: .warn) }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                            withAnimation { if banner?.text == message { banner = nil } }
                        }
                    }
                }
        }
        .padding(DS.Spacing.md)
        .clayCard(cornerRadius: DS.Radius.lg)
        .frame(maxWidth: maxW)
    }

    // MARK: - Helpers

    private func restOrCooldownValue() -> String {
        if engine.isRestActive() {
            return Clock.countdownText(engine.remainingRestSeconds())
        }
        let cooldown = engine.remainingCooldownText()
        if !cooldown.isEmpty {
            return cooldown
        }
        return engine.dailyRemainingText()
    }

    private func restOrCooldownLabel() -> String {
        if engine.isRestActive() { return "休息剩余" }
        if !engine.remainingCooldownText().isEmpty { return "冷却剩余" }
        return "今日剩余"
    }

    private var displayedQuestion: QuestionItem? {
        answerFeedback == nil ? engine.currentQuizQuestion() : frozenQuestion
    }

    private func bannerView(_ message: BannerMessage) -> some View {
        HStack(spacing: DS.Spacing.sm) {
            Image(systemName: message.tone.icon)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(message.tone.color)
            Text(message.text)
                .font(.rounded(17, weight: .bold))
                .foregroundStyle(DS.Color.textPrimary)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, DS.Spacing.md)
        .padding(.vertical, DS.Spacing.sm)
        .background(message.tone.color.opacity(0.14))
        .cornerRadius(DS.Radius.md)
        .overlay(
            RoundedRectangle(cornerRadius: DS.Radius.md)
                .stroke(message.tone.color.opacity(0.4), lineWidth: DS.Border.thin)
        )
    }
}

// MARK: - Option Button Style

enum OptionFeedback: Equatable {
    case none, correct, wrong, dimmed
}

private struct ClayOptionButtonStyle: ButtonStyle {
    let feedback: OptionFeedback

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(fill)
            .cornerRadius(DS.Radius.md)
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.md)
                    .stroke(border, lineWidth: DS.Border.regular)
            )
            .shadow(color: DS.ClayShadow.buttonOuter, radius: configuration.isPressed ? 3 : 6, y: configuration.isPressed ? 2 : 4)
            .scaleEffect(configuration.isPressed ? 0.98 : (feedback == .correct ? 1.015 : 1.0))
            .opacity(opacity)
            .animation(.interactiveSpring(response: 0.2, dampingFraction: 0.7), value: configuration.isPressed)
            .animation(.spring(response: 0.3, dampingFraction: 0.65), value: feedback)
    }

    private var fill: Color {
        switch feedback {
        case .none, .dimmed: return DS.Color.clay
        case .correct: return DS.Color.success.opacity(0.18)
        case .wrong: return DS.Color.error.opacity(0.16)
        }
    }

    private var border: Color {
        switch feedback {
        case .none, .dimmed: return DS.Color.clayBorder
        case .correct: return DS.Color.success
        case .wrong: return DS.Color.error
        }
    }

    private var opacity: Double {
        feedback == .dimmed ? 0.55 : 1.0
    }
}

private enum BannerTone {
    case success, warn, info

    var color: Color {
        switch self {
        case .success: return DS.Color.success
        case .warn: return DS.Color.accent
        case .info: return DS.Color.primary
        }
    }

    var icon: String {
        switch self {
        case .success: return "checkmark.circle.fill"
        case .warn: return "exclamationmark.circle.fill"
        case .info: return "heart.circle.fill"
        }
    }
}

private struct BannerMessage: Equatable {
    var text: String
    var tone: BannerTone
}
