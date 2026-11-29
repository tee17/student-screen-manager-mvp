# 统一设置面板重构 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 把主控面板与家长端合并为单一窗口，改为 macOS 设置风格（左侧边栏 5 分类 + 右侧分组表单），配置即时生效。

**Architecture:** 新增 `SettingsView.swift`（`NavigationSplitView` + 侧边栏 `List` + `Form(.grouped)` 页面 + 工具栏 + 保存 toast）。用一个 `@MainActor` 的 `SettingsDraft`（`ObservableObject`）承接可编辑字段，控件改动经去抖后调用现有 `engine.updateSettings`。`main.swift` 的 guardian/`default` 分支改用 `SettingsView`；随后移除独立 `parent` 进程窗口并删除旧视图文件。

**Tech Stack:** Swift + SwiftUI（macOS 26），`swiftc` 直接编译 `StudentScreenManagerMac/*.swift`，无 Xcode/SPM。

## Global Constraints

- 项目**非 git 仓库**：不执行任何 `git` 命令；每个任务以"构建 + smoke 通过"为检查点。
- 构建：`cd macos && bash build_macos.sh`；smoke：`cd macos && ./build/StudentScreenManagerMac smoke` → 成功打印 `SMOKE PASSED`。
- 视觉：尽量原生 macOS（系统控件/语义色/`Form(.grouped)`/侧边栏 `List`）；不引用 `DS` 设计系统；中文标签。
- 交互：配置**即时生效**（去抖 ~0.45s），无"保存配置"按钮；密码用显式"更新密码"按钮。
- 不改动锁屏（`LockShellView`）与引擎/存储逻辑。
- **不新增任何注释。**
- 侧边栏 5 分类固定为：概览 / 学生与时间 / 答题与奖励 / 安全 / 记录。

---

### Task 1: 创建设置窗口外壳 + 概览页，并接入 main.swift

**Files:**
- Create: `macos/StudentScreenManagerMac/SettingsView.swift`
- Modify: `macos/StudentScreenManagerMac/main.swift`（guardian 分支与 `default` 分支的窗口内容）

**Interfaces:**
- Consumes: `GuardianEngine`（`settings`/`runtime`/`updateSettings`/`statusText`/`dailyRemainingText`/`sessionRemainingText`/`quizBonusText`/`snapshot`）、`UserAnalytics(store:engine:)`、`PolicyCatalog`、`GradeBands`、`Difficulties`、`SecurityUtil`、`LaunchAgentManager`。
- Produces: `SettingsView(engine:onLaunchWatchdog:)`、`enum SettingsCategory`、`@MainActor final class SettingsDraft: ObservableObject`（含 `bound(_:)`、`scheduleSave()`、`commit()`、`reload()`、`updatePassword(_:)`），以及占位页 `ChildTimeSettingsPage` / `QuizRewardSettingsPage` / `SecuritySettingsPage` / `RecordsSettingsPage`（Task 2/3 填充实现）。
  - `SettingsDraft.bound<T>(_ keyPath: ReferenceWritableKeyPath<SettingsDraft, T>) -> Binding<T>`：读写并触发去抖保存。

- [ ] **Step 1: 创建 `SettingsView.swift`（完整文件）**

```swift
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

    private let engine: GuardianEngine
    private var saveTask: Task<Void, Never>?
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
        saveTask?.cancel()
        saveTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 450_000_000)
            guard !Task.isCancelled else { return }
            commit()
        }
    }

    func commit() {
        var s = engine.settings
        let trimmed = childName.trimmingCharacters(in: .whitespaces)
        s.childProfile.childName = trimmed.isEmpty ? "学生" : trimmed
        if let a = Int(age), a >= 1, a <= 99 { s.childProfile.age = a }
        s.childProfile.gradeBand = gradeBand
        s.timePolicy.reminderMinutes = Int(reminderMinutes)
        s.timePolicy.sessionLimitMinutes = Int(sessionLimitMinutes)
        s.timePolicy.dailyLimitMinutes = Int(dailyLimitMinutes)
        s.timePolicy.dailyQuizCapMinutes = Int(dailyQuizCapMinutes)
        s.timePolicy.quietHoursStart = SettingsDraft.timeString(quietStart)
        s.timePolicy.quietHoursEnd = SettingsDraft.timeString(quietEnd)
        s.timePolicy.autoStartEnabled = autoStartEnabled
        engine.updateSettings(s)
        LaunchAgentManager.applyAutoStart(enabled: autoStartEnabled)
        onSaved?()
    }

    func updatePassword(_ newPassword: String) {
        guard !newPassword.isEmpty else { return }
        var s = engine.settings
        let salt = SecurityUtil.createSalt()
        s.parentPasswordSalt = salt
        s.parentPasswordHash = SecurityUtil.hashPassword(newPassword, salt: salt)
        engine.updateSettings(s)
        onSaved?()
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

    init(engine: GuardianEngine, onLaunchWatchdog: @escaping () -> Void) {
        self.engine = engine
        self.onLaunchWatchdog = onLaunchWatchdog
        _draft = StateObject(wrappedValue: SettingsDraft(engine: engine))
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
            SecuritySettingsPage(draft: draft, passwordField: $passwordField)
        case .records:
            RecordsSettingsPage(engine: engine)
        }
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
            Section("状态") {
                LabeledContent("当前状态", value: engine.statusText())
                LabeledContent("今日剩余", value: engine.dailyRemainingText())
                LabeledContent("本轮剩余", value: engine.sessionRemainingText())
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
        Text("学生与时间")
    }
}

struct QuizRewardSettingsPage: View {
    @ObservedObject var engine: GuardianEngine
    @ObservedObject var draft: SettingsDraft
    var body: some View {
        Text("答题与奖励")
    }
}

struct SecuritySettingsPage: View {
    @ObservedObject var draft: SettingsDraft
    @Binding var passwordField: String
    var body: some View {
        Text("安全")
    }
}

struct RecordsSettingsPage: View {
    @ObservedObject var engine: GuardianEngine
    var body: some View {
        Text("记录")
    }
}
```

- [ ] **Step 2: 将 `main.swift` 的 guardian 分支窗口内容改为 `SettingsView`**

把 `case "guardian":` 中的窗口构造：

```swift
    let window = runSwiftUIWindow(
        title: "\(AppInfo.appName) · Guardian",
        size: NSSize(width: 1100, height: 760),
        showDock: false,
        startApp: false,
        content: GuardianView(
            engine: coordinator.engine,
            onOpenParent: { ProcessLauncher.launch(mode: "parent") },
            onLaunchWatchdog: { ProcessLauncher.launch(mode: "watchdog") }
        ),
        configure: { win in
            win.delegate = WindowDelegate.shared
        }
    )
```

改为：

```swift
    let window = runSwiftUIWindow(
        title: AppInfo.appName,
        size: NSSize(width: 900, height: 620),
        showDock: false,
        startApp: false,
        content: SettingsView(
            engine: coordinator.engine,
            onLaunchWatchdog: { ProcessLauncher.launch(mode: "watchdog") }
        ),
        configure: { win in
            win.delegate = WindowDelegate.shared
        }
    )
```

- [ ] **Step 3: 将 `main.swift` 的 `default:` 分支窗口内容改为 `SettingsView`（同样修改）**

把 `default:` 分支中的窗口构造（与 Step 2 相同的 `GuardianView(...)` 形式，标题为 `"\(AppInfo.appName) · Guardian"`、尺寸 `1100×760`）改为：

```swift
    let window = runSwiftUIWindow(
        title: AppInfo.appName,
        size: NSSize(width: 900, height: 620),
        showDock: false,
        startApp: false,
        content: SettingsView(
            engine: coordinator.engine,
            onLaunchWatchdog: { ProcessLauncher.launch(mode: "watchdog") }
        ),
        configure: { win in
            win.delegate = WindowDelegate.shared
        }
    )
```

- [ ] **Step 4: 构建**

Run: `cd macos && bash build_macos.sh 2>&1 | grep -E "error:|Built:"`
Expected: `Built: .../StudentScreenManagerMac`，无 `error:`。（`GuardianView` 变为未使用但仍在编译，属预期。）

- [ ] **Step 5: 运行 smoke**

Run: `cd macos && ./build/StudentScreenManagerMac smoke`
Expected: `SMOKE PASSED`

---

### Task 2: 实现"学生与时间"与"答题与奖励"页

**Files:**
- Modify: `macos/StudentScreenManagerMac/SettingsView.swift`（替换两个占位 `ChildTimeSettingsPage`、`QuizRewardSettingsPage`）

**Interfaces:**
- Consumes: `SettingsDraft.bound(_:)`、`PolicyCatalog.allowedDifficulties(for:)`、`Difficulties.all`、`engine.settings.unlockPacks`。

- [ ] **Step 1: 替换 `ChildTimeSettingsPage` 实现**

将：

```swift
struct ChildTimeSettingsPage: View {
    @ObservedObject var draft: SettingsDraft
    var body: some View {
        Text("学生与时间")
    }
}
```

替换为：

```swift
struct ChildTimeSettingsPage: View {
    @ObservedObject var draft: SettingsDraft

    var body: some View {
        Form {
            Section("学生信息") {
                TextField("姓名", text: draft.bound(\.childName))
                TextField("年龄", text: draft.bound(\.age))
                Picker("年级带", selection: draft.bound(\.gradeBand)) {
                    ForEach(GradeBands.all, id: \.self) { band in
                        Text(band).tag(band)
                    }
                }
            }
            Section("时间规则") {
                sliderRow("提醒阈值", keyPath: \.reminderMinutes, range: 5...120)
                sliderRow("单次锁定阈值", keyPath: \.sessionLimitMinutes, range: 10...240)
                sliderRow("每日上限", keyPath: \.dailyLimitMinutes, range: 30...480)
            }
            Section("安静时段") {
                DatePicker("开始", selection: draft.bound(\.quietStart), displayedComponents: .hourAndMinute)
                DatePicker("结束", selection: draft.bound(\.quietEnd), displayedComponents: .hourAndMinute)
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
```

- [ ] **Step 2: 替换 `QuizRewardSettingsPage` 实现**

将：

```swift
struct QuizRewardSettingsPage: View {
    @ObservedObject var engine: GuardianEngine
    @ObservedObject var draft: SettingsDraft
    var body: some View {
        Text("答题与奖励")
    }
}
```

替换为：

```swift
struct QuizRewardSettingsPage: View {
    @ObservedObject var engine: GuardianEngine
    @ObservedObject var draft: SettingsDraft

    var body: some View {
        Form {
            Section("每日答题奖励上限") {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("上限")
                        Spacer()
                        Text("\(Int(draft.dailyQuizCapMinutes)) 分钟").monospacedDigit().foregroundStyle(.secondary)
                    }
                    Slider(value: draft.bound(\.dailyQuizCapMinutes), in: 0...120, step: 5)
                    Text("设为 0 表示禁用答题奖励；每答对一题奖励约 2~4 分钟。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Section("可用内容") {
                LabeledContent("已启用学科", value: engine.settings.enabledSubjects.joined(separator: "、"))
                LabeledContent("可用难度", value: PolicyCatalog.allowedDifficulties(for: engine.settings.childProfile.gradeBand).map(Difficulties.label).joined(separator: "、"))
            }
            Section("恢复包") {
                ForEach(Difficulties.all, id: \.self) { diff in
                    if let pack = engine.settings.unlockPacks[diff] {
                        LabeledContent(Difficulties.label(for: diff)) {
                            Text("\(pack.questionCount) 题/包 · 每题 +\(pack.rewardMinutes) 分钟")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}
```

- [ ] **Step 3: 构建**

Run: `cd macos && bash build_macos.sh 2>&1 | grep -E "error:|Built:"`
Expected: `Built: ...`，无 `error:`。

- [ ] **Step 4: 运行 smoke**

Run: `cd macos && ./build/StudentScreenManagerMac smoke`
Expected: `SMOKE PASSED`

---

### Task 3: 实现"安全"与"记录"页

**Files:**
- Modify: `macos/StudentScreenManagerMac/SettingsView.swift`（替换两个占位 `SecuritySettingsPage`、`RecordsSettingsPage`）

**Interfaces:**
- Consumes: `SettingsDraft.bound(_:)`、`SettingsDraft.updatePassword(_:)`、`engine.snapshot().recentEvents`、`engine.adminAuditLogs(limit:)`。

- [ ] **Step 1: 替换 `SecuritySettingsPage` 实现**

将：

```swift
struct SecuritySettingsPage: View {
    @ObservedObject var draft: SettingsDraft
    @Binding var passwordField: String
    var body: some View {
        Text("安全")
    }
}
```

替换为：

```swift
struct SecuritySettingsPage: View {
    @ObservedObject var draft: SettingsDraft
    @Binding var passwordField: String

    var body: some View {
        Form {
            Section("家长密码") {
                SecureField("新密码（留空则不修改）", text: $passwordField)
                Button("更新密码") {
                    draft.updatePassword(passwordField)
                    passwordField = ""
                }
                .disabled(passwordField.isEmpty)
            }
            Section("启动与后台") {
                Toggle("开机自动启动守护进程", isOn: draft.bound(\.autoStartEnabled))
            }
        }
        .formStyle(.grouped)
    }
}
```

- [ ] **Step 2: 替换 `RecordsSettingsPage` 实现**

将：

```swift
struct RecordsSettingsPage: View {
    @ObservedObject var engine: GuardianEngine
    var body: some View {
        Text("记录")
    }
}
```

替换为：

```swift
struct RecordsSettingsPage: View {
    @ObservedObject var engine: GuardianEngine

    var body: some View {
        Form {
            Section("最近事件") {
                let events = engine.snapshot().recentEvents
                if events.isEmpty {
                    Text("暂无事件记录").foregroundStyle(.secondary)
                }
                ForEach(events, id: \.timestampUTC) { event in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(event.category).font(.caption.bold())
                            Spacer()
                            Text(event.timestampUTC).font(.caption2).foregroundStyle(.secondary)
                        }
                        Text(event.payload).font(.callout).foregroundStyle(.secondary)
                    }
                }
            }
            Section("管理员审计日志") {
                let logs = engine.adminAuditLogs(limit: 10)
                if logs.isEmpty {
                    Text("暂无记录").foregroundStyle(.secondary)
                }
                ForEach(logs, id: \.timestampUTC) { log in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(log.timestampUTC).font(.caption2).foregroundStyle(.secondary)
                        Text("[\(log.action)] \(log.detail)").font(.callout)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}
```

- [ ] **Step 3: 构建**

Run: `cd macos && bash build_macos.sh 2>&1 | grep -E "error:|Built:"`
Expected: `Built: ...`，无 `error:`。

- [ ] **Step 4: 运行 smoke**

Run: `cd macos && ./build/StudentScreenManagerMac smoke`
Expected: `SMOKE PASSED`

---

### Task 4: 移除独立家长端入口与旧视图文件

**Files:**
- Modify: `macos/StudentScreenManagerMac/main.swift`（删除 `parent` 分支；精简菜单；删除 `MenuBarHandler.openParent`）
- Delete: `macos/StudentScreenManagerMac/GuardianView.swift`
- Delete: `macos/StudentScreenManagerMac/ParentConsoleView.swift`

**Interfaces:**
- Consumes: Task 1–3 已使 `GuardianView`/`ParentConsoleView` 不再被引用。
- Produces: 无。

- [ ] **Step 1: 精简菜单项（`setupMenuBar`）**

将：

```swift
    let items: [(title: String, action: Selector, key: String)] = [
        ("打开家长端", #selector(h.openParent), "p"),
        ("主控面板", #selector(h.togglePanel), "g"),
        ("立即进入锁定", #selector(h.lockNow), "l"),
    ]
```

替换为：

```swift
    let items: [(title: String, action: Selector, key: String)] = [
        ("打开面板", #selector(h.togglePanel), "g"),
        ("立即进入锁定", #selector(h.lockNow), "l"),
    ]
```

- [ ] **Step 2: 删除 `MenuBarHandler.openParent` 方法**

删除以下整段：

```swift
    @objc func openParent() {
        ProcessLauncher.launch(mode: "parent")
    }

```

- [ ] **Step 3: 删除 `main.swift` 的 `case "parent"` 分支**

删除以下整段：

```swift
case "parent":
    let lock = SingleInstanceLock(name: AppInfo.parentLockName)
    if !lock.isOwner { exit(0) }
    runSwiftUIWindow(
        title: "\(AppInfo.appName) · 家长端",
        size: NSSize(width: 1120, height: 780),
        content: ParentConsoleView(engine: coordinator.engine)
    )
```

- [ ] **Step 4: 删除旧视图文件**

删除文件 `macos/StudentScreenManagerMac/GuardianView.swift` 与 `macos/StudentScreenManagerMac/ParentConsoleView.swift`。

（删除前确认无其他引用：`grep -rn "GuardianView\|ParentConsoleView\|ParentTab" macos/StudentScreenManagerMac` 应只剩这两个文件自身的定义，无外部引用。）

- [ ] **Step 5: 构建**

Run: `cd macos && bash build_macos.sh 2>&1 | grep -E "error:|Built:"`
Expected: `Built: ...`，无 `error:`。

- [ ] **Step 6: 运行 smoke**

Run: `cd macos && ./build/StudentScreenManagerMac smoke`
Expected: `SMOKE PASSED`

---

### Task 5: 全链路验证并重启生效

**Files:** 无代码改动（验证任务）。

- [ ] **Step 1: 引用清理确认**

Run: `cd macos && grep -rn "GuardianView\|ParentConsoleView\|ParentTab\|mode: \"parent\"\|openParent" StudentScreenManagerMac`
Expected: 无输出（全部清理干净）。

- [ ] **Step 2: 干净构建**

Run: `cd macos && bash build_macos.sh 2>&1 | grep -E "error:|Built:"`
Expected: `Built: ...`，无 `error:`。

- [ ] **Step 3: 运行 smoke**

Run: `cd macos && ./build/StudentScreenManagerMac smoke`
Expected: `SMOKE PASSED`

- [ ] **Step 4: 重启 guardian 使新二进制生效**

Run: `launchctl kickstart -k "gui/$(id -u)/com.studentscreenmanager.guardian"`
Then: `sleep 12 && cat ~/Library/Application\ Support/StudentScreenManagerMac/runtime/guardian-heartbeat.txt`
Expected: 心跳时间更新为当前时间。

- [ ] **Step 5: 人工验收（用户执行）**

1. 菜单栏盾牌 →「打开面板」：出现单一设置窗口，左侧 5 分类。
2. 切换 5 个分类，界面原生、排版清晰。
3. 学生与时间 / 答题与奖励：改字段 → 右下出现"已保存"，`engine` 即时生效。
4. 安全：输入新密码点"更新密码"；切换开机自启。
5. 工具栏「立即锁定」→ 立刻进入锁屏。
6. 深色/浅色模式均正常。

---

## Self-Review

**1. Spec coverage：**
- 单窗口侧边栏 5 分类 → Task 1（外壳/侧边栏）+ Task 2/3（页面）。
- 工具栏动作 → Task 1 Step 1。
- 概览内容 → Task 1 `OverviewSettingsPage`。
- 学生与时间 / 答题与奖励 / 安全 / 记录 → Task 2/3。
- 即时生效 + "已保存" toast + 去抖 → Task 1 `SettingsDraft`。
- 菜单精简 + 移除 parent → Task 4。
- 原生风格（`Form(.grouped)`/系统控件/语义色/不引用 DS）→ 全部任务。
- 验证 → Task 5。

**2. Placeholder scan：** Task 1 中的 `Text("学生与时间")` 等为**有意的占位**，并在 Task 2/3 明确替换；非计划失败。无 TBD/TODO。

**3. Type consistency：** `SettingsDraft.bound<T>(ReferenceWritableKeyPath<SettingsDraft, T>) -> Binding<T>` 在 Task 1 定义，Task 2/3 一致使用；`SettingsView` 的页面构造签名（`ChildTimeSettingsPage(draft:)`、`QuizRewardSettingsPage(engine:draft:)`、`SecuritySettingsPage(draft:passwordField:)`、`RecordsSettingsPage(engine:)`）与 Task 1 的 `detailView` 调用一致，Task 2/3 保持签名不变。
