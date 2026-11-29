# 每日答题上限可配置 + 连续答题无弹窗 实现计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 把"每日答题奖励上限"做成家长端可配置项（按年级默认、0=禁用），并让锁屏答题连续进行、全程无系统弹窗。

**Architecture:** `TimePolicy` 用一个可解码兼容的 `dailyQuizCapMinutes` 字段替换冗余的 `dailyBonusCapMinutes`；引擎按年级回填旧数据并统一读取该值；家长端新增滑块；锁屏用内联横幅替代 `.alert` 并自动进入下一题。

**Tech Stack:** Swift 5 / SwiftUI / AppKit，`swiftc` 直接编译（无 Xcode 工程、无 SPM）。

## Global Constraints

- 构建命令：`cd macos && bash build_macos.sh`（成功时输出 `Built: .../StudentScreenManagerMac`）。
- 冒烟测试：`cd macos && ./build/StudentScreenManagerMac smoke`，成功输出 `SMOKE PASSED`。
- 每个检查点运行"构建 + 冒烟"测试；提交前检查变更只包含预期源码与文档。
- 界面文案使用简体中文；不得新增 emoji 到源码之外的产物（内联文案可出现表情符号以保持儿童反馈的亲切感，但代码注释遵循仓库现行风格）。
- 设计系统变量以 `DesignSystem.swift` 为准：`DS.Color.success/accent/primary/accentGreen/clay/clayBorder/textPrimary/textSecondary`、`DS.Radius.*`、`DS.Border.*`、`Font.rounded(_:weight:)`。
- 默认儿童档案：`小明`、age 11、`GradeBands.primaryUpper`。
- 目标：任何中间任务结束后代码都应能通过 `build_macos.sh` 编译。

---

### Task 1: 可配置字段全链路（模型 / 默认值 / 引擎 / 守卫面板 / 冒烟）

**Files:**
- Modify: `macos/StudentScreenManagerMac/Models.swift:58-69`（`TimePolicy`）
- Modify: `macos/StudentScreenManagerMac/PolicyCatalog.swift:52-94`
- Modify: `macos/StudentScreenManagerMac/GuardianEngine.swift:23-30, 294-303, 365-375, 513-525`
- Modify: `macos/StudentScreenManagerMac/GuardianView.swift:121`
- Modify: `macos/StudentScreenManagerMac/SmokeVerifier.swift:15, 150` 以及新增用例

**Interfaces:**
- Produces: `TimePolicy.dailyQuizCapMinutes: Int`（`-1` 表示未设置）；`PolicyCatalog.defaultQuizCapMinutes(for: String) -> Int`；`GuardianEngine.dailyQuizCapMinutes() -> Int`。
- Consumes: 无。

- [ ] **Step 1: 替换 `TimePolicy` 字段**

将 `Models.swift` 中的 `TimePolicy` 改为（`dailyBonusCapMinutes` → `dailyQuizCapMinutes`）：

```swift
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
```

- [ ] **Step 2: 在同文件新增自定义解码扩展（保留成员初始化器）**

在 `Models.swift` 文件末尾追加（`CodingKeys` 必须与 Step 1 字段一致）：

```swift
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
```

- [ ] **Step 3: 更新 `PolicyCatalog`**

在 `PolicyCatalog.swift` 中：`timePolicy(for:)` 返回体里把 `dailyBonusCapMinutes: daily,` 改为 `dailyQuizCapMinutes: defaultQuizCapMinutes(for: gradeBand),`；并新增：

```swift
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
```

- [ ] **Step 4: 更新 `GuardianEngine.dailyQuizCapMinutes()`**

把现有按年级 `switch` 的实现整体替换为：

```swift
func dailyQuizCapMinutes() -> Int {
    max(0, settings.timePolicy.dailyQuizCapMinutes)
}
```

- [ ] **Step 5: 迁移回填（旧数据）**

在 `GuardianEngine.reload()` 中，`settings = store.loadSettings()` 之后、`runtime = store.loadRuntime(...)` 之前插入 `normalizeTimePolicy()`；并新增方法：

```swift
private func normalizeTimePolicy() {
    guard settings.timePolicy.dailyQuizCapMinutes < 0 else { return }
    settings.timePolicy.dailyQuizCapMinutes =
        PolicyCatalog.defaultQuizCapMinutes(for: settings.childProfile.gradeBand)
    store.saveSettings(settings)
}
```

- [ ] **Step 6: 移除 `updateSettings` 里的旧赋值**

在 `GuardianEngine.updateSettings(_:)` 删除这一行：

```swift
updated.timePolicy.dailyBonusCapMinutes = updated.timePolicy.dailyLimitMinutes
```

- [ ] **Step 7: 恢复包可用性判断改用新值**

在 `GuardianEngine.unlockPackDisabledReason(_:)` 中，把两处 `Double(settings.timePolicy.dailyBonusCapMinutes)` 改为 `Double(dailyQuizCapMinutes())`（共 2 行，分别是 `>=` 与 `+ pack.rewardMinutes >` 两个判断）。

- [ ] **Step 8: 守卫面板显示改用新值**

`GuardianView.swift:121`：

```swift
detail3: ("奖励上限", "", engine.runtime.quizBonusGrantedTodayMinutes, Double(engine.settings.timePolicy.dailyQuizCapMinutes))
```

- [ ] **Step 9: 更新 `SmokeVerifier` 既有断言**

- `SmokeVerifier.swift:15`：`testSettings.timePolicy.dailyBonusCapMinutes = 999` → `testSettings.timePolicy.dailyQuizCapMinutes = 999`。
- `SmokeVerifier.swift:150`：`Double(engine.settings.timePolicy.dailyBonusCapMinutes)` → `Double(engine.settings.timePolicy.dailyQuizCapMinutes)`。

- [ ] **Step 10: 新增封顶用例**

在 `SmokeVerifier.run()` 的 `// --- Test 5: bonus cap ---` 块之后、`return finish(failures: failures)` 之前插入：

```swift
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
    guard capStartErr.isEmpty, let capQ = engine.currentQuizQuestion() else {
        failures.append("dailyCap.start\(i): \(capStartErr)")
        break
    }
    _ = engine.submitQuizAnswer(capQ.answerIndex)
}
if engine.runtime.quizBonusGrantedTodayMinutes != 2 {
    failures.append("dailyCap.notEnforced: \(engine.runtime.quizBonusGrantedTodayMinutes) != 2")
}
```

- [ ] **Step 11: 构建**

Run: `cd macos && bash build_macos.sh`
Expected: 输出 `Built: macos/build/StudentScreenManagerMac`，无 `error:`。

- [ ] **Step 12: 冒烟检查点**

Run: `cd macos && ./build/StudentScreenManagerMac smoke`
Expected: 输出 `SMOKE PASSED`。

---

### Task 2: 家长端"每日答题上限"滑块

**Files:**
- Modify: `macos/StudentScreenManagerMac/ParentConsoleView.swift:21, 145-146, 644-652, 680-685, 693-698, 716-721`

**Interfaces:**
- Consumes: `TimePolicy.dailyQuizCapMinutes`（Task 1）。
- Produces: 无。

- [ ] **Step 1: 新增状态变量**

在 `ParentConsoleView.swift` 的 `@State private var dailyLimitMinutes = 90.0`（第 21 行）之后新增：

```swift
    @State private var dailyQuizCapMinutes = 30.0
```

- [ ] **Step 2: 新增滑块**

在"时间规则"区块 `sliderField(label: "每日上限", value: $dailyLimitMinutes, range: 30...480)`（第 145 行）之后新增一行：

```swift
                        sliderField(label: "每日答题上限", value: $dailyQuizCapMinutes, range: 0...120)
```

（`sliderField` 已内置 `step: 5`，无需改动。）

- [ ] **Step 3: 变更对比**

在 `changedFields()` 中，第 651 行"每日上限"对比之后新增：

```swift
        if Int(dailyQuizCapMinutes) != s.timePolicy.dailyQuizCapMinutes {
            result.append("每日答题上限：\(s.timePolicy.dailyQuizCapMinutes) → \(Int(dailyQuizCapMinutes)) 分钟")
        }
```

- [ ] **Step 4: 载入**

在 `load()` 中，`dailyLimitMinutes = Double(engine.settings.timePolicy.dailyLimitMinutes)`（第 682 行）之后新增：

```swift
        dailyQuizCapMinutes = Double(engine.settings.timePolicy.dailyQuizCapMinutes)
```

- [ ] **Step 5: 保存（`save()` 与 `autoSave()` 各一处）**

在 `save()` 的 `settings.timePolicy.dailyLimitMinutes = Int(dailyLimitMinutes)`（第 695 行）之后，与 `autoSave()` 的对应行（第 718 行）之后，各新增：

```swift
        settings.timePolicy.dailyQuizCapMinutes = Int(dailyQuizCapMinutes)
```

- [ ] **Step 6: 构建**

Run: `cd macos && bash build_macos.sh`
Expected: 无 `error:`，输出 `Built: ...`。

- [ ] **Step 7: 运行检查点**

Run: `cd macos && ./build/StudentScreenManagerMac smoke`
Expected: `SMOKE PASSED`。
（人工验收：打开家长端 → "配置" → "时间规则"，可见"每日答题上限"滑块，范围 0–120、步进 5；拖动到 0 保存后，答题答对不再增加时长。）

---

### Task 3: 连续答题去弹窗（对错内联 + 自动进下一题 + 家长错误内联）

**Files:**
- Modify: `macos/StudentScreenManagerMac/LockShellView.swift`

**Interfaces:**
- Consumes: `GuardianEngine.submitQuizAnswer(_:) -> QuizAnswerResult`（含 `success/moveNext/rewardMinutes`）、`engine.currentQuizQuestion()`、`engine.parentUnlock(password:minutes:)`。
- Produces: 视图内部状态 `banner: BannerMessage?`、`frozenQuestion: QuestionItem?`；内部类型 `BannerMessage`、`BannerTone`。

- [ ] **Step 1: 替换顶部状态**

把 LockShellView 顶部状态块里：

```swift
    @State private var showAlert = false
    @State private var alertMessage = ""
```

替换为：

```swift
    @State private var banner: BannerMessage?
    @State private var frozenQuestion: QuestionItem?
```

（保留 `parentPassword`、`currentTime`、`answerFeedback` 不变。）

- [ ] **Step 2: 新增横幅类型与视图**

在文件底部（`ClayOptionButtonStyle` 之后）追加：

```swift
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
```

并在 `LockShellView` 内新增渲染方法：

```swift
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
```

- [ ] **Step 3: 用横幅覆盖层替换 `.alert`**

在 `body` 的 `ZStack { ... }` 上，把：

```swift
            .alert(alertMessage, isPresented: $showAlert) {
                Button("好的") { }
            }
```

整段删除，替换为：

```swift
            .overlay(alignment: .top) {
                if let banner {
                    bannerView(banner)
                        .frame(maxWidth: 560)
                        .padding(.horizontal, DS.Spacing.xxxl)
                        .padding(.top, DS.Spacing.lg)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: banner)
```

- [ ] **Step 4: 用"冻结题"显示当前题**

在 `LockShellView` 内新增计算属性：

```swift
    private var displayedQuestion: QuestionItem? {
        answerFeedback == nil ? engine.currentQuizQuestion() : frozenQuestion
    }
```

并把 `body` 中：

```swift
                    if let question = engine.currentQuizQuestion() {
                        quizCard(question: question, maxW: maxW)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else {
                        restCard(maxW: maxW)
                            .transition(.opacity)
                    }
```

替换为：

```swift
                    if let question = displayedQuestion {
                        quizCard(question: question, maxW: maxW)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else {
                        restCard(maxW: maxW)
                            .transition(.opacity)
                    }
```

- [ ] **Step 5: 重写选项点击逻辑（自动进题、无弹窗）**

把 `quizCard` 内选项 `Button(action:)` 的闭包中"`guard answerFeedback == nil`"到"`withAnimation(.easeInOut(duration: 0.3)) { ... }`"整段，替换为：

```swift
                Button(action: {
                    guard answerFeedback == nil else { return }
                    frozenQuestion = question
                    let correctIdx = question.answerIndex
                    let result = engine.submitQuizAnswer(index)
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        answerFeedback = (index, correctIdx, result.success)
                        if result.moveNext {
                            banner = BannerMessage(
                                text: result.success ? "答对啦！+1 分钟 🎉" : "没关系，继续加油～",
                                tone: result.success ? .success : .warn
                            )
                        } else if result.success {
                            banner = BannerMessage(
                                text: "全部完成！获得 \(result.rewardMinutes) 分钟，马上回来玩！",
                                tone: .success
                            )
                        } else {
                            banner = BannerMessage(text: "练习完成，这次没有获得时间，休息 1 分钟～", tone: .warn)
                        }
                    }
                    let delay: Double = result.moveNext ? 0.9 : 1.2
                    DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            answerFeedback = nil
                            frozenQuestion = nil
                            banner = nil
                        }
                        if !result.moveNext {
                            onStateChange()
                        }
                    }
                }) {
                    optionRow(index: index, option: option)
                }
```

- [ ] **Step 6: 家长密码错误改为内联**

把 `parentCard` 中 `SecureField` 的 `.onSubmit` 内容替换为：

```swift
                .onSubmit {
                    let result = engine.parentUnlock(password: parentPassword, minutes: 480)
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
```

- [ ] **Step 7: 删除无用方法**

删除 `LockShellView` 内已不再引用的 `showMessage(_:)` 方法。

- [ ] **Step 8: 构建**

Run: `cd macos && bash build_macos.sh`
Expected: 无 `error:`（若提示 `showAlert`/`alertMessage`/`showMessage` 未定义，说明替换未完成）。

- [ ] **Step 9: 运行检查点**

Run: `cd macos && ./build/StudentScreenManagerMac smoke`
Expected: `SMOKE PASSED`。
（人工验收：进入锁屏答题，答题后无系统弹窗；对错以内联横幅显示；约 0.9 秒后自动进入下一题。）

---

### Task 4: 护眼提示改内联自动消失

**Files:**
- Modify: `macos/StudentScreenManagerMac/LockShellView.swift`

**Interfaces:**
- Consumes: `GuardianEngine.showEyeCareTip`、`currentEyeCareTip`、`dismissEyeCareTip()`。
- Produces: 无。

- [ ] **Step 1: 移除覆盖卡调用**

在 `body` 的 `ZStack { ... }` 上，删除整段 `.overlay( Group { if engine.showEyeCareTip, let tip = engine.currentEyeCareTip { eyeCareOverlay(tip: tip) ... } } .animation(...) )`。

- [ ] **Step 2: 在顶部横幅覆盖层中加入护眼行**

把 Task 3 Step 3 生成的覆盖层扩展为：

```swift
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
```

- [ ] **Step 3: 自动消失**

在 `body`（`GeometryReader` 内 `ZStack` 的修饰符链上，与 `.onAppear` 同级）新增：

```swift
            .onChange(of: engine.showEyeCareTip) { _, shown in
                guard shown else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                    engine.dismissEyeCareTip()
                }
            }
```

- [ ] **Step 4: 删除旧的覆盖卡函数**

删除 `LockShellView` 内的 `eyeCareOverlay(tip:)` 方法（不再引用）。

- [ ] **Step 5: 构建**

Run: `cd macos && bash build_macos.sh`
Expected: 无 `error:`（若提示 `eyeCareOverlay` 未定义，说明仍有调用未删）。

- [ ] **Step 6: 运行检查点**

Run: `cd macos && ./build/StudentScreenManagerMac smoke`
Expected: `SMOKE PASSED`。
（人工验收：答题全部答错时，护眼提示以顶部内联横幅出现，约 4 秒后自动消失，无需点击；全程无覆盖卡/弹窗。）

---

### Task 5: 最终全链路验证

**Files:** 无（仅验证）。

- [ ] **Step 1: 干净构建**

Run: `cd macos && bash build_macos.sh`
Expected: `Built: ...`。

- [ ] **Step 2: 冒烟**

Run: `cd macos && ./build/StudentScreenManagerMac smoke`
Expected: `SMOKE PASSED`。

- [ ] **Step 3: 重启 guardian 加载新二进制**

Run: `launchctl kickstart -k "gui/$(id -u)/com.studentscreenmanager.guardian"`
Expected: 数秒后 `ps aux | grep StudentScreenManagerMac` 可见 `guardian` 进程（若短暂为空属 launchd 10s 节流，稍候再看）。

- [ ] **Step 4: 人工端到端验收**

1. 家长端 → "时间规则"：把"每日答题上限"设为 0，保存；再设为 3，保存。
2. 菜单栏盾牌 → "立即进入锁定"：连续答题，确认无系统弹窗、对错内联、自动进下一题。
3. 全部答对时确认按封顶累计；全部答错时确认护眼横幅 4 秒自动消失、无覆盖卡。

---

## Self-Review

**Spec coverage:**
- §3.1 模型（删 `dailyBonusCapMinutes`、加 `dailyQuizCapMinutes`、自定义解码）→ Task 1 Step 1-2。
- §3.2 默认值与 `defaultQuizCapMinutes` → Task 1 Step 3。
- §3.3 引擎（读取、迁移、恢复包判断、移除旧赋值）→ Task 1 Step 4-7。
- §3.4 家长端滑块与读写 → Task 2。
- §3.5 守卫面板 → Task 1 Step 8。
- §3.6 连续答题无弹窗、`frozenQuestion`、家长内联、护眼内联 → Task 3、Task 4。
- §四 测试（字段改名 + 封顶用例）→ Task 1 Step 9-10、Task 5。

**Placeholder scan:** 无 TBD/TODO；每个代码步骤均给出完整代码。

**Type consistency:** `dailyQuizCapMinutes`（Int）在模型、目录、引擎、家长端、守卫面板、冒烟中命名一致；`defaultQuizCapMinutes(for:) -> Int` 仅 Task 1 定义并使用；`BannerMessage/BannerTone` 仅 LockShellView 内部使用；`submitQuizAnswer` 返回字段 `success/moveNext/rewardMinutes` 与引擎实现一致。
