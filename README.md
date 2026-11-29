# 学生屏幕管理软件 Student Screen Manager

面向家庭单机场景的学生电脑使用时间管理软件。项目包含当前维护的 macOS 原生实现、Windows 原生实现，以及早期 Python/Tkinter MVP 源码。

## 主要功能

- 连续使用与每日使用时长统计、休息提醒。
- 单次时长上限、每日总上限、安静时段和休息倒计时。
- 多屏全屏应用内锁屏、媒体暂停和锁屏后自动睡眠。
- 语数英答题恢复：锁屏后直接出题，整套 5 题全部答对才获得时长并解锁。
- 简单 / 中等 / 困难分别奖励 10 / 15 / 20 分钟，受每日答题奖励上限约束。
- 家长密码验证、今日扩免、安静时段豁免和本地审计记录。
- SQLite 本地持久化、后台 watchdog、登录自启动。
- 小学客观题题库与本地内置题库。

## 目录结构

```text
.
├─ macos/                     # 当前维护的 Swift + SwiftUI + AppKit 实现
│  ├─ StudentScreenManagerMac/
│  └─ build_macos.sh
├─ native/                    # Windows C# + WPF 实现
│  ├─ src/
│  └─ build_native.bat
├─ screen_manager/            # 早期 Python/Tkinter MVP
├─ docs/                      # 设计文档与历史实现计划
├─ app.py
├─ build.py
└─ smoke_test.py
```

运行数据库、日志、缓存和构建产物均被 `.gitignore` 排除，不应提交。

## macOS 构建与测试

要求：macOS 13+、Xcode Command Line Tools、Swift 5.9+。

```bash
cd macos
bash build_macos.sh
./build/StudentScreenManagerMac smoke
```

构建产物：

- `macos/dist/StudentScreenManagerMac.app`
- `macos/dist/StudentScreenManagerMac-1.0.0.dmg`

详见 [macOS 说明](macos/README.md)。

## Windows 构建与测试

原生实现使用系统自带 `csc.exe` 编译 WPF 程序，SQLite 原生 DLL 从当前用户的 NuGet 缓存读取。

```bat
native\build_native.bat
native\bin\StudentScreenManagerNative.exe smoke
```

详见 [Windows 原生说明](native/README.md)。

早期 Python MVP 需要 Python 3.10+，运行时不依赖第三方 Python 包：

```powershell
python app.py
python smoke_test.py
python build.py
```

## 安全说明

- 首次启动的默认家长密码为 `1234`，请在家长设置中立即修改。
- 家长密码只保存加盐哈希，但本地 SQLite 数据库仍属于敏感用户数据，不应上传或分享。
- 本项目面向获得设备管理授权的家庭用户，不是 MDM、驱动级防绕过或远程监控系统。

## 题库来源与许可

小学语文、数学、英语客观题来自 [congcong-school](https://github.com/wuwangzhang1216/congcong-school) v1.8.3，共 20,895 道，导入版本标记为 `congcong-v1.8.3-2026-11-28`。

上游 MIT 许可证保留在 [macos/StudentScreenManagerMac/Resources/congcong-school-LICENSE.txt](macos/StudentScreenManagerMac/Resources/congcong-school-LICENSE.txt)。幼儿园、初中和高中继续使用项目内置题目。教材内容的再分发权应由使用者根据所在地区法规自行核实。

## 许可证

项目源码采用 [MIT License](LICENSE)。第三方题库遵循其上游许可证。
