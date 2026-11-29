# Student Screen Manager macOS

macOS 原生实现，采用 `Swift + SwiftUI + AppKit + SQLite3`，通过 `swiftc` 直接构建，无需 Xcode 工程或第三方 Swift 包。

## 功能

- 学生使用计时、休息提醒、单次与每日上限、安静时段。
- 多屏全屏应用内锁屏、媒体暂停、锁屏后自动睡眠。
- 锁屏后直接显示选择题；整套 5 题全部答对才发放奖励并解锁。
- 简单 / 中等 / 困难全对分别奖励 10 / 15 / 20 分钟，受每日上限约束。
- 家长密码放行、今日扩免、安静时段豁免、审计记录。
- SQLite 持久化、LaunchAgent 自启动、watchdog 和趣味答题反馈。

## 构建

要求 macOS 13+、Xcode Command Line Tools 和 Swift 5.9+。

```bash
cd macos
bash build_macos.sh
```

输出：

- `dist/StudentScreenManagerMac.app`
- `dist/StudentScreenManagerMac-1.0.0.dmg`
- `dist/StudentScreenManagerMac-1.0.0.dmg.sha256`

## 测试

```bash
cd macos
./build/StudentScreenManagerMac smoke
```

覆盖题库完整性、设置持久化、全对解锁、部分答对不解锁、奖励上限、冷却、安静时段、家长放行和跨实例恢复。

## 运行模式

```bash
./build/StudentScreenManagerMac guardian
./build/StudentScreenManagerMac quizdemo
./build/StudentScreenManagerMac smoke
```

- `guardian`：默认模式，菜单栏入口、计时与锁屏守护。
- `quizdemo`：使用临时数据库预览答题体验。
- `smoke`：无界面回归测试。

## 数据与安全

- 数据库位于 `~/Library/Application Support/StudentScreenManagerMac/`。
- 默认家长密码为 `1234`，首次使用后必须修改。
- `runtime/`、`build/`、`dist/` 和本地数据库不应提交。
- 当前为应用内全屏锁屏与睡眠控制，不包含 MDM 级防绕过、驱动级键位拦截或远程管理。

## 题库

`StudentScreenManagerMac/Resources/congcong_questions.json` 来自 [congcong-school](https://github.com/wuwangzhang1216/congcong-school) v1.8.3，包含 20,895 道小学客观题。上游 MIT 许可证与资源一同保留。
