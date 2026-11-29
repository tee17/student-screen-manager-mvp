# 难度加权答题奖励 设计文档

日期：2026-10-18
状态：已确认
关联：`2026-10-18-daily-quiz-cap-and-frictionless-quiz-design.md`（积分制与每日上限）

## 背景与问题

当前答题解锁为固定"每题答对 +1 分钟"，且每次固定 5 题。因此一次满分（5 题全对）仅奖励 **5 分钟** 可玩时间，奖励偏短，激励不足。

默认小学高年级（小明）相关阈值：

- 单次会话上限 `sessionLimitMinutes = 30`
- 每日总时长 `dailyLimitMinutes = 90`
- 每日答题奖励上限 `dailyQuizCapMinutes = 30`
- 每日答题解锁次数上限 `maxQuizUnlocksPerDay = 5`

## 目标

- 一次答完全部 5 题全对的奖励大致落在 10–15 分钟区间（不一次吃满每日上限）。
- 越难的题奖励越多，鼓励挑战。
- 尽量复用现有字段与流程，减少改动面。

## 设计

### 1. 奖励模型（按难度加权）

每题答对奖励的分钟数按难度区分，复用现有字段 `UnlockPack.rewardMinutes` 表示"每题奖励分钟数"：

| 难度 | 每题分钟 | 单次满分（5 题） |
| --- | --- | --- |
| 简单 easy | +2 | 10 分钟 |
| 中等 medium | +3 | 15 分钟 |
| 困难 hard | +4 | 20 分钟 |

数据来源：`PolicyCatalog.unlockPacks()`，单一数据源。

### 2. 引擎（`GuardianEngine.submitQuizAnswer`）

- 将每题答对奖励由固定 `1` 改为 `settings.unlockPacks[difficulty]?.rewardMinutes ?? 1`。
- 仍受每日答题上限约束：`actualEarned = min(perCorrect, 剩余上限)`；剩余上限为 0 时不发放。
- 结算与解锁流程不变：答完全部 5 题且 `earnedMinutes > 0` → 解锁；否则 60 秒冷却 + 护眼提示。

### 3. 锁屏文案（`LockShellView`）

- 顶部提示由 `答对一题，多玩 1 分钟` 改为 `答对越多、越难，多玩越多`（避免与动态奖励矛盾）。
- 答对横幅由 `答对啦！+1 分钟 🎉` 改为 `答对啦！+\(result.rewardMinutes) 分钟 🎉`（按实际发放值）。
- 全部完成横幅保持 `全部完成！获得 \(result.rewardMinutes) 分钟……`（已是动态值）。

### 4. 家长端（`ParentConsoleView`）

- 恢复包行由 `每题 +1 分钟` 改为 `每题 +\(pack.rewardMinutes) 分钟`（随难度显示 2/3/4）。

### 5. 测试（`SmokeVerifier`）

- 用例 3：简单难度满分奖励断言由 `5` 改为 `10`。
- 其余用例（错误流程、每日上限）逻辑不变；用例 6 中 cap=2、简单每题 2 分钟，首个答对即达上限，断言 `quizBonusGrantedTodayMinutes == 2` 仍成立。

## 不改动

- 每日答题奖励上限字段与语义（`dailyQuizCapMinutes`）。
- 每次固定 5 题。
- 解锁 / 冷却 / 护眼流程。
- 数据存储结构（`rewardMinutes` 字段已存在，无需迁移）。

## 兼容性

- `UnlockPack.rewardMinutes` 语义由"整包奖励"细化为"每题奖励"，字段名与类型不变。
- **需要迁移已安装数据**：`unlockPacks` 为持久化字段且无自定义入口，旧安装会残留旧值（如简单 1 题/15 分钟），导致本次改动不生效。因此在 `GuardianEngine` 加载/刷新/保存设置时用 `PolicyCatalog.unlockPacks()` 重建恢复包（`normalizeUnlockPacks()`），并在 smoke 中加回归用例（陈旧值 1/15 → 期望 5/2）。

## 成功标准

- 简单满分一次 = 10 分钟，中等 = 15，困难 = 20。
- 每日累计奖励不超过 `dailyQuizCapMinutes`。
- `build_macos.sh` 无错误；`smoke` 输出 `SMOKE PASSED`。
