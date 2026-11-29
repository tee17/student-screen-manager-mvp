import SwiftUI

enum SettingsCategory: String, CaseIterable, Identifiable {
    case overview = "概览"
    case childTime = "学生与时间"
    case quizReward = "答题与奖励"
    case security = "安全"
    case records = "记录"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .overview: return "gauge.medium"
        case .childTime: return "person.text.rectangle"
        case .quizReward: return "star.circle"
        case .security: return "lock.shield"
        case .records: return "list.bullet.rectangle"
        }
    }
}

@MainActor
final class SettingsDraft: ObservableObject {
    @Published var childName: String
    @Published var age: String
    @Published var gradeBand: String
    @Published var reminderMinutes: Double
    @Published var sessionLimitMinutes: Double
    @Published var dailyLimitMinutes: Double
    @Published var dailyQuizCapMinutes: Double
    @Published var quietStart: Date
    @Published var quietEnd: Date
    @Published var autoStartEnabled: Bool
    @Published private(set) var validationMessage: String?

    private let engine: GuardianEngine
    private var saveTask: Task<Void, Never>?
    private var hasPendingChanges = false
    var onSaved: (() -> Void)?

    init(engine: GuardianEngine) {
        self.engine = engine
        let s = engine.settings
        childName = s.childProfile.childName
        age = "\(s.childProfile.age)"
        gradeBand = s.childProfile.gradeBand
        reminderMinutes = Double(s.timePolicy.reminderMinutes)
        sessionLimitMinutes = Double(s.timePolicy.sessionLimitMinutes)
        dailyLimitMinutes = Double(s.timePolicy.dailyLimitMinutes)
        dailyQuizCapMinutes = Double(s.timePolicy.dailyQuizCapMinutes)
        quietStart = SettingsDraft.timeToDate(s.timePolicy.quietHoursStart)
        quietEnd = SettingsDraft.timeToDate(s.timePolicy.quietHoursEnd)
        autoStartEnabled = LaunchAgentManager.isAutoStartEnabled()
    }

    func reload() {
        saveTask?.cancel()
        hasPendingChanges = false
        validationMessage = nil
        let s = engine.settings
        childName = s.childProfile.childName
        age = "\(s.childProfile.age)"
        gradeBand = s.childProfile.gradeBand
        reminderMinutes = Double(s.timePolicy.reminderMinutes)
        sessionLimitMinutes = Double(s.timePolicy.sessionLimitMinutes)
        dailyLimitMinutes = Double(s.timePolicy.dailyLimitMinutes)
        dailyQuizCapMinutes = Double(s.timePolicy.dailyQuizCapMinutes)
        quietStart = SettingsDraft.timeToDate(s.timePolicy.quietHoursStart)
        quietEnd = SettingsDraft.timeToDate(s.timePolicy.quietHoursEnd)
        autoStartEnabled = LaunchAgentManager.isAutoStartEnabled()
    }

    func bound<T>(_ keyPath: ReferenceWritableKeyPath<SettingsDraft, T>) -> Binding<T> {
        Binding(
            get: { self[keyPath: keyPath] },
            set: { self[keyPath: keyPath] = $0; self.scheduleSave() }
        )
    }

    func scheduleSave() {
        hasPendingChanges = true
        saveTask?.cancel()
        saveTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard !Task.isCancelled else { return }
            commit()
        }
    }

    func flushPendingSave() {
        guard hasPendingChanges else { return }
        saveTask?.cancel()
        commit()
    }

    @discardableResult
    func commit() -> Bool {
        guard applyDraft() else { return false }
        hasPendingChanges = false
        onSaved?()
        return true
    }

    func updatePassword(_ newPassword: String) -> Bool {
        guard applyDraft() else { return false }
        var s = engine.settings
        let salt = SecurityUtil.createSalt()
        s.parentPasswordSalt = salt
        s.parentPasswordHash = SecurityUtil.hashPassword(newPassword, salt: salt)
        engine.updateSettings(s)
        hasPendingChanges = false
        onSaved?()
        return true
    }

    private func applyDraft() -> Bool {
        let trimmed = childName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let ageValue = Int(age), (1...99).contains(ageValue) else {
            age = "\(engine.settings.childProfile.age)"
            validationMessage = "请输入 1–99 岁之间的年龄。"
            return false
        }
        validationMessage = nil

        var s = engine.settings
        s.childProfile.childName = trimmed.isEmpty ? "学生" : trimmed
        s.childProfile.age = ageValue
        s.childProfile.gradeBand = gradeBand
        s.timePolicy.reminderMinutes = Int(min(max(reminderMinutes, 5), 120))
        s.timePolicy.sessionLimitMinutes = Int(min(max(sessionLimitMinutes, 10), 240))
        s.timePolicy.dailyLimitMinutes = Int(min(max(dailyLimitMinutes, 30), 480))
        s.timePolicy.dailyQuizCapMinutes = Int(min(max(dailyQuizCapMinutes, 0), 120))
        s.timePolicy.quietHoursStart = SettingsDraft.timeString(quietStart)
        s.timePolicy.quietHoursEnd = SettingsDraft.timeString(quietEnd)
        let autoStartChanged = s.timePolicy.autoStartEnabled != autoStartEnabled
        s.timePolicy.autoStartEnabled = autoStartEnabled
        engine.updateSettings(s)
        if autoStartChanged {
            LaunchAgentManager.applyAutoStart(enabled: autoStartEnabled)
        }
        return true
    }

    static func timeToDate(_ time: String) -> Date {
        let parts = time.split(separator: ":")
        let hour = Int(parts.first ?? "0") ?? 0
        let minute = Int(parts.last ?? "0") ?? 0
        return Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date()
    }

    static func timeString(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }
}

struct SettingsView: View {
    @ObservedObject var engine: GuardianEngine
    let onLaunchWatchdog: () -> Void

    @StateObject private var draft: SettingsDraft
    @State private var selection: SettingsCategory? = .overview
    @State private var showSaved = false
    @State private var passwordField = ""
    @State private var confirmPasswordField = ""
    @State private var securityMessage: String?
    @State private var securityMessageIsError = false

    init(engine: GuardianEngine, onLaunchWatchdog: @escaping () -> Void) {
        self.engine = engine
        self.onLaunchWatchdog = onLaunchWatchdog
        _draft = StateObject(wrappedValue: SettingsDraft(engine: engine))
    }

    func flushPendingSave() {
        draft.flushPendingSave()
    }

    var body: some View {
        NavigationSplitView {
            List(SettingsCategory.allCases, selection: $selection) { cat in
                Label(cat.rawValue, systemImage: cat.icon).tag(cat)
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 180, ideal: 205, max: 240)
            .navigationTitle(AppInfo.appName)
        } detail: {
            detailView
                .navigationTitle((selection ?? .overview).rawValue)
                .toolbar {
                    ToolbarItemGroup(placement: .primaryAction) {
                        Button {
                            engine.manualLock()
                        } label: {
                            Label("立即锁定", systemImage: "lock.fill")
                        }
                        .tint(.red)
                        Button {
                            onLaunchWatchdog()
                        } label: {
                            Label("启动守护进程", systemImage: "antenna.radiowaves.left.and.right")
                        }
                    }
                }
        }
        .frame(minWidth: 780, minHeight: 560)
        .overlay(alignment: .bottom) {
            if showSaved {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    Text("已保存").font(.callout.weight(.medium))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(.regularMaterial, in: Capsule())
                .shadow(radius: 8, y: 3)
                .padding(.bottom, 16)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: showSaved)
        .onAppear {
            draft.reload()
            draft.onSaved = { flashSaved() }
        }
        .onDisappear {
            draft.flushPendingSave()
        }
        .onChange(of: selection) { _, _ in
            draft.flushPendingSave()
        }
    }

    @ViewBuilder
    private var detailView: some View {
        switch selection ?? .overview {
        case .overview:
            OverviewSettingsPage(engine: engine)
        case .childTime:
            ChildTimeSettingsPage(draft: draft)
        case .quizReward:
            QuizRewardSettingsPage(engine: engine, draft: draft)
        case .security:
            SecuritySettingsPage(
                draft: draft,
                passwordField: $passwordField,
                confirmPasswordField: $confirmPasswordField,
                message: $securityMessage,
                messageIsError: $securityMessageIsError,
                onUpdate: updateParentPassword
            )
        case .records:
            RecordsSettingsPage(engine: engine)
        }
    }

    private func updateParentPassword() {
        let newPassword = passwordField
        guard newPassword.count >= 4 else {
            securityMessage = "密码至少需要 4 位。"
            securityMessageIsError = true
            return
        }
        guard newPassword == confirmPasswordField else {
            securityMessage = "两次输入的密码不一致。"
            securityMessageIsError = true
            return
        }
        guard draft.updatePassword(newPassword) else {
            securityMessage = draft.validationMessage ?? "请先检查学生信息。"
            securityMessageIsError = true
            return
        }
        passwordField = ""
        confirmPasswordField = ""
        securityMessage = "家长密码已更新。"
        securityMessageIsError = false
    }

    private func flashSaved() {
        showSaved = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            showSaved = false
        }
    }
}

struct OverviewSettingsPage: View {
    @ObservedObject var engine: GuardianEngine
    @StateObject private var analytics: UserAnalytics

    init(engine: GuardianEngine) {
        self.engine = engine
        _analytics = StateObject(wrappedValue: UserAnalytics(store: engine.store, engine: engine))
    }

    var body: some View {
        Form {
            Section {
                HStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(engine.runtime.isLocked ? Color.orange.opacity(0.16) : Color.green.opacity(0.16))
                            .frame(width: 58, height: 58)
                        Image(systemName: engine.runtime.isLocked ? "lock.fill" : "lock.shield.fill")
                            .font(.system(size: 27, weight: .bold))
                            .foregroundStyle(engine.runtime.isLocked ? Color.orange : Color.green)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(engine.settings.childProfile.childName)
                            .font(.title2.bold())
                        Text(engine.statusText())
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(engine.dailyRemainingText())
                            .font(.title2.monospacedDigit())
                            .foregroundStyle(.primary)
                        Text("今日剩余")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 6)
            }
            Section("状态") {
                LabeledContent("本轮剩余", value: engine.sessionRemainingText())
                LabeledContent("今日已用", value: engine.todayUsageText())
                LabeledContent("守护进程", value: ProcessLauncher.isGuardianAlive() ? "运行中" : "未运行")
                if engine.runtime.parentGrantedTodayMinutes > 0 {
                    LabeledContent("家长放行", value: "今日已扩免")
                }
            }
            Section("今日使用") {
                usageProgressRow
            }
            Section("答题奖励") {
                LabeledContent("今日奖励", value: engine.quizBonusText())
                LabeledContent("恢复次数", value: "\(engine.runtime.quizUnlockSuccessCountToday) 次")
                rewardProgressRow
            }
            Section("行为分析") {
                Text(analytics.weeklyUsageReport())
                    .font(.callout)
                    .foregroundStyle(.secondary)
                ForEach(analytics.subjectPerformance(), id: \.0) { subject, accuracy in
                    LabeledContent(subject) {
                        Text("\(Int(accuracy))%")
                            .monospacedDigit()
                            .foregroundStyle(accuracy >= 70 ? Color.green : (accuracy >= 40 ? Color.orange : Color.red))
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private var usageProgressRow: some View {
        let used = engine.runtime.todayUsageMinutes
        let limit = Double(engine.settings.timePolicy.dailyLimitMinutes)
        let fraction = limit > 0 ? min(used / limit, 1.0) : 0
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("用量")
                Spacer()
                Text("\(Int(used)) / \(Int(limit)) 分钟").monospacedDigit().foregroundStyle(.secondary)
            }
            ProgressView(value: fraction).tint(fraction >= 0.8 ? Color.orange : Color.accentColor)
        }
    }

    private var rewardProgressRow: some View {
        let used = engine.runtime.quizBonusGrantedTodayMinutes
        let cap = Double(engine.settings.timePolicy.dailyQuizCapMinutes)
        let fraction = cap > 0 ? min(used / cap, 1.0) : 0
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("奖励上限")
                Spacer()
                Text("\(Int(used)) / \(Int(cap)) 分钟").monospacedDigit().foregroundStyle(.secondary)
            }
            ProgressView(value: fraction).tint(fraction >= 0.8 ? Color.orange : Color.green)
        }
    }
}

struct ChildTimeSettingsPage: View {
    @ObservedObject var draft: SettingsDraft

    var body: some View {
        Form {
            if let message = draft.validationMessage {
                Section {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .font(.callout.weight(.medium))
                        .foregroundStyle(.orange)
                }
            }
            Section("学生信息") {
                TextField("姓名", text: draft.bound(\.childName))
                TextField("年龄", text: draft.bound(\.age))
                    .frame(width: 90)
                Picker("年级带", selection: draft.bound(\.gradeBand)) {
                    ForEach(GradeBands.all, id: \.self) { band in
                        Text(band).tag(band)
                    }
                }
                Text("年龄和年级用于自动选择合适难度的题目。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("时间规则") {
                sliderRow("提醒阈值", keyPath: \.reminderMinutes, range: 5...120)
                sliderRow("单次锁定阈值", keyPath: \.sessionLimitMinutes, range: 10...240)
                sliderRow("每日上限", keyPath: \.dailyLimitMinutes, range: 30...480)
            }
            Section("安静时段") {
                DatePicker("开始", selection: draft.bound(\.quietStart), displayedComponents: .hourAndMinute)
                DatePicker("结束", selection: draft.bound(\.quietEnd), displayedComponents: .hourAndMinute)
                Text("安静时段内会自动锁定；家长放行后，当天不再受安静时段限制。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private func sliderRow(_ title: String, keyPath: ReferenceWritableKeyPath<SettingsDraft, Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text("\(Int(draft[keyPath: keyPath])) 分钟").monospacedDigit().foregroundStyle(.secondary)
            }
            Slider(value: draft.bound(keyPath), in: range, step: 5)
        }
    }
}

struct QuizRewardSettingsPage: View {
    @ObservedObject var engine: GuardianEngine
    @ObservedObject var draft: SettingsDraft
    @AppStorage("quizSoundEnabled") private var quizSoundEnabled = true
    @AppStorage("quizAnimationsEnabled") private var quizAnimationsEnabled = true

    var body: some View {
        Form {
            Section("答题体验") {
                Toggle("答题音效", isOn: $quizSoundEnabled)
                Toggle("庆祝动画", isOn: $quizAnimationsEnabled)
                Text("答对、答错和闯关成功会有不同的轻提示音与动画；开启“减少动态效果”后会自动简化动画。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("每日答题奖励上限") {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("上限")
                        Spacer()
                        Text("\(Int(draft.dailyQuizCapMinutes)) 分钟").monospacedDigit().foregroundStyle(.secondary)
                    }
                    Slider(value: draft.bound(\.dailyQuizCapMinutes), in: 0...120, step: 5)
                    Text("设为 0 表示禁用答题奖励；整套 5 题全部答对才解锁，简单 / 中等 / 困难分别奖励 10 / 15 / 20 分钟，并受此上限约束。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Section("可用内容") {
                LabeledContent("当前年级", value: engine.settings.childProfile.gradeBand)
                LabeledContent("已启用学科", value: engine.settings.enabledSubjects.joined(separator: "、"))
                LabeledContent("可用难度", value: PolicyCatalog.allowedDifficulties(for: engine.settings.childProfile.gradeBand).map(Difficulties.label).joined(separator: "、"))
                Text("锁屏后会自动随机出题，不需要学生选择科目或难度。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("题库来源") {
                LabeledContent("义务教育题目", value: QuestionSeedBank.importedQuestionCount > 0 ? "\(QuestionSeedBank.importedQuestionCount.formatted()) 道" : "未加载")
                LabeledContent("题库版本", value: QuestionSeedBank.questionBankVersion)
                Text("小学语文、数学、英语题目来自 congcong-school 开源题库，已筛选为当前应用可用的客观题。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Link("查看上游题库与许可证", destination: URL(string: "https://github.com/wuwangzhang1216/congcong-school")!)
                    .font(.caption)
                if engine.settings.childProfile.gradeBand == GradeBands.kindergarten || engine.settings.childProfile.gradeBand == GradeBands.juniorHigh || engine.settings.childProfile.gradeBand == GradeBands.seniorHigh {
                    Text("上游题库仅覆盖小学 1—6 年级；幼儿园、初中和高中继续使用应用内置题目。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Section("恢复包") {
                ForEach(Difficulties.all, id: \.self) { diff in
                    if let pack = engine.settings.unlockPacks[diff] {
                        LabeledContent(Difficulties.label(for: diff)) {
                            Text("\(pack.questionCount) 题全对 · 共 +\(pack.questionCount * pack.rewardMinutes) 分钟")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

struct SecuritySettingsPage: View {
    @ObservedObject var draft: SettingsDraft
    @Binding var passwordField: String
    @Binding var confirmPasswordField: String
    @Binding var message: String?
    @Binding var messageIsError: Bool
    let onUpdate: () -> Void

    var body: some View {
        Form {
            Section("家长密码") {
                SecureField("新密码", text: $passwordField)
                    .onSubmit(onUpdate)
                SecureField("再次输入新密码", text: $confirmPasswordField)
                    .onSubmit(onUpdate)
                HStack {
                    Button("更新密码", action: onUpdate)
                        .disabled(passwordField.isEmpty || confirmPasswordField.isEmpty)
                    Spacer()
                    if let message {
                        Label(message, systemImage: messageIsError ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                            .font(.callout)
                            .foregroundStyle(messageIsError ? Color.red : Color.green)
                    }
                }
                Text("至少 4 位。家长密码用于锁屏放行和重要操作确认。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("启动与后台") {
                Toggle("开机自动启动", isOn: draft.bound(\.autoStartEnabled))
                Text("开启后，登录 macOS 时自动启动守护进程，持续管理使用时间。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

struct RecordsSettingsPage: View {
    @ObservedObject var engine: GuardianEngine

    var body: some View {
        TimelineView(.periodic(from: .now, by: 2.0)) { _ in
            formContent
        }
    }

    private var formContent: some View {
        Form {
            Section("最近事件") {
                let events = engine.snapshot().recentEvents
                if events.isEmpty {
                    emptyState(icon: "clock.badge.questionmark", title: "暂无事件", detail: "锁定、答题和家长放行会显示在这里。")
                }
                ForEach(events, id: \.id) { event in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(event.category)
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(displayTime(event.timestampUTC))
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                        Text(event.payload)
                            .font(.callout)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 2)
                }
            }
            Section("管理员审计日志") {
                let logs = engine.adminAuditLogs(limit: 10)
                if logs.isEmpty {
                    emptyState(icon: "checklist", title: "暂无记录", detail: "密码更新和家长放行会留下审计记录。")
                }
                ForEach(logs, id: \.id) { log in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(displayTime(log.timestampUTC))
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                        Text("[\(log.action)] \(log.detail)")
                            .font(.callout)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .formStyle(.grouped)
    }

    private func emptyState(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.secondary)
                .frame(width: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.callout.weight(.medium))
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 6)
    }

    private func displayTime(_ value: String) -> String {
        guard let date = Clock.parseUTC(value) else { return value }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "MM-dd HH:mm"
        return formatter.string(from: date)
    }
}
