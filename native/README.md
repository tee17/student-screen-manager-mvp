# Student Screen Manager Native

Windows 原生实现目录，采用 `C# + WPF + csc` 编译方式，避免依赖本机缺失的 .NET SDK。

## 目录

- `src/`：原生代码
- `bin/`：编译输出
- `build_native.bat`：本地构建脚本

## 构建

```bat
native\build_native.bat
```

产物：

- `native\bin\StudentScreenManagerNative.exe`

## 运行模式

```bat
StudentScreenManagerNative.exe guardian
StudentScreenManagerNative.exe parent
StudentScreenManagerNative.exe watchdog
StudentScreenManagerNative.exe smoke
```

便捷脚本：

- `native\run_guardian.bat`
- `native\run_parent_console.bat`

说明：

- `guardian`：主守护界面，同时负责计时、锁定判断和多屏锁屏页
- `parent`：家长本地配置页
- `watchdog`：检测 guardian 是否存活，不在则拉起
- `smoke`：无界面烟雾验证，结果写到 `%LOCALAPPDATA%\StudentScreenManagerNative\runtime\smoke-result.txt`

如果 `%LOCALAPPDATA%` 当前不可写，程序会自动回退到 `native\bin\runtime\` 下存放数据库和运行文件。

## 当前实现边界

- 已实现：本地 SQLite、年级分层规则、语数英内置题库、单次锁定/每日上限/安静时段、休息恢复、答题恢复、家长密码放行、多屏全屏锁屏、开机自启注册、基础 watchdog
- 未实现：安装器、真正的系统级键位拦截、服务化守护、驱动级防绕过、白名单应用、远程家长端、云同步
