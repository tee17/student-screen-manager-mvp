# 每日答题奖励上限可配置 + 连续答题无弹窗 设计文档

- 日期：2026-10-18
- 状态：已确认，待实现
- 范围：macOS 版（`macos/StudentScreenManagerMac/`）
- 目标平台：macOS 13+，SwiftUI，`swiftc` 编译（无 Xcode 工程）

## 一、背景与目标

当前存在两套不一致的"上限"：

1. `GuardianEngine.dailyQuizCapMinutes()`：按年级**写死**（幼儿园 15 / 小学低 20 / 小学高 30 / 初中 40 / 高中 50），用于答题奖励累积。
2. `TimePolicy.dailyBonusCapMinutes`：在 `updateSettings` 中被自动设成"每日总时长"，用于恢复包可用性判断与守卫面板"奖励上限"显示。

这导致语义混淆、家长无法调整答题奖励上限。

同时，锁屏答题每答一题都会弹出系统 `.alert` 确认框（`LockShellView.swift`），打断连续作答体验。

本设计达成两个目标：

- **目标 1**：把"每日答题奖励上限"做成家长端可配置项，默认按年级取值，全局统一使用。
- **目标 2**：连续答题全程无系统弹窗；答对/答错以内联反馈呈现并自动进入下一题；护眼提示改为内联自动消失横幅。

## 二、需求确认（已与用户确认）

- 每日答题奖励上限为**独立字段**，默认**按年级**取值，家长可单独调整。
- 家长端取值范围 **0–120 分钟，步进 5**；**0 = 禁用答题奖励**（答对不再给时长，但答题仍可进行）。
- 滑块放在家长端"时间规则"区块；并**一并修正守卫面板**的"奖励上限"显示为该新值。
- 答题**连续进行**：答对/答错**不使用弹窗确认**；尽量不设计弹窗，保证流畅。
- 护眼小课堂由覆盖卡改为**内联横幅，自动消失**。

## 三、详细设计

### 3.1 数据模型 — `Models.swift`

- `TimePolicy` 结构体：**移除** `dailyBonusCapMinutes`，**新增** `var dailyQuizCapMinutes: Int`。
- 为保留合成成员初始化器（`PolicyCatalog` 依赖），自定义解码写在**同文件的 extension** 中：

  ```swift
  extension TimePolicy {
      private enum CodingKeys: String, CodingKey {
          case reminderMinutes, sessionLimitMinutes, dailyLimitMinutes
          case quietHoursStart, quietHoursEnd, maxQuizUnlocksPerDay
          case dailyQuizCapMinutes, parentOverrideMinutes, restUnlockMinutes, autoStartEnabled
      }
      init(from decoder: Decoder) throws {
          let c = try decoder.container(keyedBy: CodingKeys.self)
          reminderMinutes      = try c.decodeIfPresent(Int.self,    forKey: .reminderMinutes)      ?? 25
          sessionLimitMinutes  = try c.decodeIfPresent(Int.self,    forKey: .sessionLimitMinutes)  ?? 30
          dailyLimitMinutes    = try c.decodeIfPresent(Int.self,    forKey: .dailyLimitMinutes)    ?? 90
          quietHoursStart      = try c.decodeIfPresent(String.self, forKey: .quietHoursStart)      ?? "21:00"
          quietHoursEnd        = try c.decodeIfPresent(String.self, forKey: .quietHoursEnd)        ?? "07:00"
          maxQuizUnlocksPerDay = try c.decodeIfPresent(Int.self,    forKey: .maxQuizUnlocksPerDay) ?? 5
          // 哨兵 -1 表示"旧数据未包含该字段"，由引擎按年级回填
          dailyQuizCapMinutes  = try c.decodeIfPresent(Int.self,    forKey: .dailyQuizCapMinutes)  ?? -1
          parentOverrideMinutes = try c.decodeIfPresent(Int.self,   forKey: .parentOverrideMinutes) ?? 30
          restUnlockMinutes    = try c.decodeIfPresent(Int.self,    forKey: .restUnlockMinutes)    ?? 5
          autoStartEnabled     = try c.decodeIfPresent(Bool.self,   forKey: .autoStartEnabled)     ?? true
      }
  }
  ```

- 编码仍使用合成实现；旧 JSON 中多余/缺失字段均安全（`decodeIfPresent` 容忍缺失，多余键被忽略）。

### 3.2 默认值 — `PolicyCatalog.swift`

- `timePolicy(for:)`：移除 `dailyBonusCapMinutes`，新增 `dailyQuizCapMinutes`，按年级取值：

  | 年级带 | 值（分钟） |
  |---|---|
  | kindergarten | 15 |
  | primaryLower | 20 |
  | primaryUpper | 30 |
  | juniorHigh | 40 |
  | seniorHigh | 50 |
  | default | 30 |

- 新增：

  ```swift
  static func defaultQuizCapMinutes(for gradeBand: String) -> Int
  ```

  供迁移回填与默认值共用（单一数据源）。

### 3.3 引擎 — `GuardianEngine.swift`

- `dailyQuizCapMinutes()` 改为返回 `max(0, settings.timePolicy.dailyQuizCapMinutes)`。
- 载入后规范化：若 `settings.timePolicy.dailyQuizCapMinutes < 0`，回填 `PolicyCatalog.defaultQuizCapMinutes(for: settings.childProfile.gradeBand)` 并 `saveSettings`（仅首次迁移写盘一次）。
- `unlockPackDisabledReason(_:)` 中两处 `settings.timePolicy.dailyBonusCapMinutes` → `dailyQuizCapMinutes()`。
- `updateSettings(_:)` 删除 `updated.timePolicy.dailyBonusCapMinutes = updated.timePolicy.dailyLimitMinutes`。
- 答题奖励累积逻辑（`submitQuizAnswer`）不变：`actualEarned = min(1, max(0, cap - 今日已得))`；cap 为 0 时不再累计。
- 引擎侧 `showEyeCareTip` / `currentEyeCareTip` / `dismissEyeCareTip()` 行为不变。

### 3.4 家长端 — `ParentConsoleView.swift`

- 新增 `@State private var dailyQuizCapMinutes = 30.0`。
- "时间规则"区块在"每日上限"下方新增：

  ```swift
  sliderField(label: "每日答题上限", value: $dailyQuizCapMinutes, range: 0...120)
  ```

  `sliderField` 已内置 `step: 5`。
- `load()`：`dailyQuizCapMinutes = Double(engine.settings.timePolicy.dailyQuizCapMinutes)`。
- `save()` 与 `autoSave()`：`settings.timePolicy.dailyQuizCapMinutes = Int(dailyQuizCapMinutes)`。
- `changedFields()`：新增对比项「每日答题上限：旧 → 新」。

### 3.5 守卫面板 — `GuardianView.swift`

- "奖励上限"一项由 `Double(engine.settings.timePolicy.dailyBonusCapMinutes)` 改为 `Double(engine.settings.timePolicy.dailyQuizCapMinutes)`。

### 3.6 连续答题无弹窗 — `LockShellView.swift`

移除该视图内**所有** `.alert` 使用。

**视图状态（新增/调整）：**

- `@State private var banner: BannerMessage?`（内联横幅：文本 + 语气 `success/info/warn`）。
- `@State private var frozenQuestion: QuestionItem?`（答题反馈期间固定显示的题）。
- 保留 `answerFeedback`（选中/正确索引 + 是否正确）。

**显示题目：** 当 `answerFeedback == nil` 时显示 `engine.currentQuizQuestion()`；否则显示 `frozenQuestion`。
（修复：引擎在 `submitQuizAnswer` 中会**立刻**前进 `currentQuestionIndex`，若直接用引擎当前题，反馈期间高亮会错位到新题。）

**点击选项流程：**

1. `frozenQuestion = 当前显示题`；`let result = engine.submitQuizAnswer(index)`。
2. 设置 `answerFeedback`（内联对错高亮）。
3. 若 `result.moveNext == true`：显示内联横幅（答对"答对啦！+1 分钟" / 答错"没关系，继续加油～"），约 **0.9 秒**后清除 `answerFeedback` 与 `frozenQuestion` → 自动显示下一题（无需确认）。
4. 若 `result.moveNext == false`（最后一题）：
   - 成功：内联横幅"全部完成！获得 `result.rewardMinutes` 分钟，马上回来玩！"，约 **1.2 秒**后 `onStateChange()` 关闭锁屏。
   - 失败：内联横幅"练习完成，这次没有获得时间，休息 1 分钟～"，锁屏保持（引擎已进入冷却并置 `showEyeCareTip`）。

**家长密码：** 移除成功/失败的 `.alert`。失败时在输入框下方以内联红字显示 `result.1`；成功时维持现有 `onStateChange()`。

**护眼提示（原覆盖卡 → 内联横幅）：**

- 当 `engine.showEyeCareTip == true` 且存在 `currentEyeCareTip` 时，在状态卡下方显示内联横幅（图标 + 文本），约 **4 秒**后调用 `engine.dismissEyeCareTip()` 自动消失，无按钮。
- 通过 `.onChange(of: engine.showEyeCareTip)` 触发定时关闭。

**横幅组件：** 新增轻量内联横幅视图（沿用 Clay 设计：圆角、柔和底色），色彩映射使用现有变量：答对 = `DS.Color.success`，答错/无奖励 = `DS.Color.accent`，护眼/提示 = `DS.Color.primary`。非模态、不阻塞交互，出现/消失用 `withAnimation`。

### 3.7 边界与异常

- cap = 0：答题仍可开始与进行；答对不给时长；答完 `totalEarned == 0` → 冷却 1 分钟 + 护眼横幅（沿用现有引擎逻辑）。
- 旧数据迁移：首次以新版本启动时，`dailyQuizCapMinutes` 缺失 → 哨兵 `-1` → 按年级回填并落盘；家长既有配置（每日上限、安静时段、密码等）全部保留。
- `dailyBonusCapMinutes` 从模型移除后，旧 JSON 中的该键被安全忽略。

## 四、测试

- 更新 `SmokeVerifier.swift`：
  - 将 `settings.timePolicy.dailyBonusCapMinutes = 999` 改为 `settings.timePolicy.dailyQuizCapMinutes = 999`。
  - Test 5 上限校验改用 `dailyQuizCapMinutes`。
  - 新增用例：设置 `dailyQuizCapMinutes = 3`，在同一会话内连续答对 4 题，断言 `runtime.quizBonusGrantedTodayMinutes == 3`（封顶生效）。
- 验证方式：`cd macos && bash build_macos.sh` 构建通过；`./build/StudentScreenManagerMac smoke` 输出 `SMOKE PASSED`。
- 交互验证（人工）：进入锁屏连续答题，确认无系统弹窗、对错内联反馈并自动进下一题；家长端可拖动"每日答题上限"至 0/120 并保存生效。

## 五、不做（Out of Scope）

- 不改动答题包结构（`unlockPacks`）与难度可用性规则之外的逻辑。
- 不重做家长端整体 UI，仅新增一个滑块。
- 不修改 `EyeCareView.swift`（现为未引用的死代码，保持原样）。
- 不改变 `pmset sleepnow` 锁屏睡眠行为。
