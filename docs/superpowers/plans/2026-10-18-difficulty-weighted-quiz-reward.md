# 难度加权答题奖励 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 把答题奖励从"每题固定 +1 分钟"改为按难度加权（简单 +2 / 中等 +3 / 困难 +4），使一次满分奖励为 10 / 15 / 20 分钟。

**Architecture:** 复用已有字段 `UnlockPack.rewardMinutes` 表示"每题奖励分钟数"；引擎 `submitQuizAnswer` 按当前难度取该值发放（受每日上限约束）；锁屏与家长端文案改为动态显示；smoke 断言随之上调。

**Tech Stack:** Swift（`swiftc`，无 Xcode/SPM），自建 smoke 测试。

## Global Constraints

- 项目**非 git 仓库**：不执行任何 `git` 命令；每个任务以"构建 + smoke 通过"作为检查点。
- 构建：`cd macos && bash build_macos.sh`；smoke：`cd macos && ./build/StudentScreenManagerMac smoke`，成功输出 `SMOKE PASSED`。
- 每题奖励分钟：简单 `2`、中等 `3`、困难 `4`（`UnlockPack.rewardMinutes`）。
- 每次固定 5 题；答完全部且累计 > 0 才解锁。
- 不改动：`dailyQuizCapMinutes` 语义、题量逻辑、解锁/冷却/护眼流程、存储结构。
- 不新增任何注释。

---

### Task 1: 引擎按难度加权发放每题奖励

**Files:**
- Modify: `macos/StudentScreenManagerMac/PolicyCatalog.swift:107-113`
- Modify: `macos/StudentScreenManagerMac/GuardianEngine.swift:243-288`
- Test: `macos/StudentScreenManagerMac/SmokeVerifier.swift:69-93`

**Interfaces:**
- Consumes: `settings.unlockPacks[difficulty]?.rewardMinutes`（`Int`，现表示每题分钟数）。
- Produces: `submitQuizAnswer(_:) -> QuizAnswerResult`，其中 `rewardMinutes` 为"本题实际发放分钟数"（未答完时），答完最后一题时为"本次累计分钟数"。

- [ ] **Step 1: 更新恢复包每题奖励值**

修改 `PolicyCatalog.swift` 的 `unlockPacks()`：

```swift
    static func unlockPacks() -> [String: UnlockPack] {
        [
            Difficulties.easy: UnlockPack(difficulty: Difficulties.easy, questionCount: 5, hintsEnabled: true, retriesPerQuestion: 1, rewardMinutes: 2),
            Difficulties.medium: UnlockPack(difficulty: Difficulties.medium, questionCount: 5, hintsEnabled: true, retriesPerQuestion: 1, rewardMinutes: 3),
            Difficulties.hard: UnlockPack(difficulty: Difficulties.hard, questionCount: 5, hintsEnabled: false, retriesPerQuestion: 0, rewardMinutes: 4)
        ]
    }
```

- [ ] **Step 2: 引擎按难度计算每题奖励**

在 `GuardianEngine.swift` 的 `submitQuizAnswer` 中，把答对分支由固定 `1` 改为按难度取值，并记录本题实际发放量。将：

```swift
        if isCorrect {
            runtime.activeQuizSession.correctCount += 1
            let dailyCap = dailyQuizCapMinutes()
            let remainingCap = max(0, dailyCap - Int(runtime.quizBonusGrantedTodayMinutes))
            if remainingCap > 0 {
                let actualEarned = min(1, remainingCap)
                runtime.activeQuizSession.earnedMinutes += actualEarned
                runtime.quizBonusGrantedTodayMinutes += Double(actualEarned)
                logEvent(category: "quiz", message: "回答正确，获得 \(actualEarned) 分钟使用时长（今日累计 \(Int(runtime.quizBonusGrantedTodayMinutes)) 分钟）。")
            } else {
                logEvent(category: "quiz", message: "回答正确，但今日答题时长已达上限。")
            }
        }
```

替换为：

```swift
        var earnedThisAnswer = 0
        if isCorrect {
            runtime.activeQuizSession.correctCount += 1
            let dailyCap = dailyQuizCapMinutes()
            let remainingCap = max(0, dailyCap - Int(runtime.quizBonusGrantedTodayMinutes))
            let perCorrect = settings.unlockPacks[runtime.activeQuizSession.difficulty]?.rewardMinutes ?? 1
            if remainingCap > 0 {
                let actualEarned = min(perCorrect, remainingCap)
                earnedThisAnswer = actualEarned
                runtime.activeQuizSession.earnedMinutes += actualEarned
                runtime.quizBonusGrantedTodayMinutes += Double(actualEarned)
                logEvent(category: "quiz", message: "回答正确，获得 \(actualEarned) 分钟使用时长（今日累计 \(Int(runtime.quizBonusGrantedTodayMinutes)) 分钟）。")
            } else {
                logEvent(category: "quiz", message: "回答正确，但今日答题时长已达上限。")
            }
        }
```

然后把该方法末尾的返回由：

```swift
        let nextMsg = isCorrect ? "回答正确，继续下一题。" : "回答错误，继续下一题。"
        return QuizAnswerResult(success: isCorrect, shouldRetry: false, moveNext: true, message: nextMsg, rewardMinutes: isCorrect ? 1 : 0)
```

改为：

```swift
        let nextMsg = isCorrect ? "回答正确，继续下一题。" : "回答错误，继续下一题。"
        return QuizAnswerResult(success: isCorrect, shouldRetry: false, moveNext: true, message: nextMsg, rewardMinutes: earnedThisAnswer)
```

（说明：`isLast` 分支的返回值不变，仍为本次 `totalEarned`。）

- [ ] **Step 3: 更新 smoke 满分奖励断言（简单满分 = 10）**

在 `SmokeVerifier.swift` 用例 3 中，将：

```swift
        if totalReward != 5 {
            failures.append("quiz.expectedFiveMinuteReward: \(totalReward)")
        }
```

改为：

```swift
        if totalReward != 10 {
            failures.append("quiz.expectedTenMinuteReward: \(totalReward)")
        }
```

- [ ] **Step 4: 构建**

Run: `cd macos && bash build_macos.sh 2>&1 | grep -E "error:|Built:"`
Expected: 输出 `Built: .../StudentScreenManagerMac`，无 `error:` 行。

- [ ] **Step 5: 运行 smoke**

Run: `cd macos && ./build/StudentScreenManagerMac smoke`
Expected: `SMOKE PASSED`

---

### Task 2: 锁屏与家长端文案改为动态奖励

**Files:**
- Modify: `macos/StudentScreenManagerMac/LockShellView.swift:193`
- Modify: `macos/StudentScreenManagerMac/LockShellView.swift:271`
- Modify: `macos/StudentScreenManagerMac/ParentConsoleView.swift:209`

**Interfaces:**
- Consumes: `QuizAnswerResult.rewardMinutes`（Task 1 产出：本题实际发放分钟数）。
- Produces: 无（纯 UI 文案）。

- [ ] **Step 1: 更新锁屏顶部提示文案**

在 `LockShellView.swift:193`，将：

```swift
                Text("答对一题，多玩 1 分钟")
```

改为：

```swift
                Text("答对越多、越难，多玩越多")
```

- [ ] **Step 2: 更新锁屏答对横幅为动态分钟数**

在 `LockShellView.swift:271`，将：

```swift
                                text: result.success ? "答对啦！+1 分钟 🎉" : "没关系，继续加油～",
```

改为：

```swift
                                text: result.success ? "答对啦！+\(result.rewardMinutes) 分钟 🎉" : "没关系，继续加油～",
```

- [ ] **Step 3: 更新家长端每题奖励文案**

在 `ParentConsoleView.swift:209`，将：

```swift
                                        Text("每题 +1 分钟")
```

改为：

```swift
                                        Text("每题 +\(pack.rewardMinutes) 分钟")
```

- [ ] **Step 4: 构建**

Run: `cd macos && bash build_macos.sh 2>&1 | grep -E "error:|Built:"`
Expected: 输出 `Built: .../StudentScreenManagerMac`，无 `error:` 行。

- [ ] **Step 5: 运行 smoke**

Run: `cd macos && ./build/StudentScreenManagerMac smoke`
Expected: `SMOKE PASSED`

---

### Task 3: 全链路验证并重启生效

**Files:**
- 无代码改动（验证任务）。

**Interfaces:**
- Consumes: Task 1、Task 2 的产出。
- Produces: 生效运行的 guardian 进程。

- [ ] **Step 1: 干净构建**

Run: `cd macos && bash build_macos.sh 2>&1 | grep -E "error:|Built:"`
Expected: `Built: .../StudentScreenManagerMac`，无 `error:`。

- [ ] **Step 2: 运行 smoke**

Run: `cd macos && ./build/StudentScreenManagerMac smoke`
Expected: `SMOKE PASSED`

- [ ] **Step 3: 重启 guardian 使新二进制生效**

Run: `launchctl kickstart -k "gui/$(id -u)/com.studentscreenmanager.guardian"`
Then: `sleep 12 && cat ~/Library/Application\ Support/StudentScreenManagerMac/runtime/guardian-heartbeat.txt`
Expected: 心跳时间更新为当前时间。

- [ ] **Step 4: 人工验收（用户执行）**

1. 重新打开家长端：恢复包行应显示"5 题/包　每题 +2/+3/+4 分钟"。
2. 菜单栏盾牌 →「立即进入锁定」连续答题：答对横幅显示实际分钟（简单 +2、中等 +3、困难 +4）；答完 5 题满分简单 = 10 分钟（中等 15、困难 20）。
3. 当日累计不超过每日答题上限（默认小学高年级 30 分钟）。

---

## Self-Review

**1. Spec coverage：**
- 奖励模型 2/3/4 → Task 1 Step 1、Step 2。
- 引擎按难度发放 + 每日上限约束 → Task 1 Step 2。
- 锁屏提示文案 → Task 2 Step 1。
- 锁屏答对横幅动态值 → Task 2 Step 2。
- 家长端文案 → Task 2 Step 3。
- smoke 断言 5→10 → Task 1 Step 3。
- 不改动项 → Global Constraints 与各任务范围一致。

**2. Placeholder scan：** 无 TBD/TODO；所有代码步骤均为完整代码。

**3. Type consistency：** `rewardMinutes`（`Int`）在 `UnlockPack`、`QuizAnswerResult` 与 UI 中用法一致；`earnedThisAnswer` 在 Step 2 内定义并使用；`unlockPacks[difficulty]?.rewardMinutes ?? 1` 默认值与既有 `?? 1` 风格一致。
