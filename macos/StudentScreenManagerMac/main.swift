import AppKit
import Foundation
import SwiftUI

let mode = CommandLine.arguments.dropFirst().first?.lowercased() ?? "guardian"

func runSwiftUIWindow<Content: View>(title: String, size: NSSize, showDock: Bool = true, startApp: Bool = true, content: Content, configure: ((NSWindow) -> Void)? = nil) -> NSWindow {
    let app = NSApplication.shared
    app.setActivationPolicy(showDock ? .regular : .accessory)
    let window = NSWindow(
        contentRect: NSRect(origin: .zero, size: size),
        styleMask: [.titled, .closable, .miniaturizable, .resizable],
        backing: .buffered,
        defer: false
    )
    window.title = title
    window.center()
    window.contentView = NSHostingView(rootView: content)
    configure?(window)
    window.makeKeyAndOrderFront(nil)
    app.activate(ignoringOtherApps: true)
    if startApp { app.run() }
    return window
}

func setupMenuBar(engine: GuardianEngine) {
    let h = MenuBarHandler.shared
    h.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    guard let item = h.statusItem, item.button != nil else { return }
    h.engine = engine
    h.updateIcon()
    let menu = NSMenu()
    h.statusMenuItem = NSMenuItem(title: "状态：运行中", action: nil, keyEquivalent: "")
    h.statusMenuItem?.isEnabled = false
    menu.addItem(h.statusMenuItem!)
    menu.addItem(NSMenuItem.separator())
    let items: [(title: String, action: Selector, key: String)] = [
        ("打开面板", #selector(h.togglePanel), "g"),
        ("立即进入锁定", #selector(h.lockNow), "l"),
    ]
    for entry in items {
        let mi = NSMenuItem(title: entry.title, action: entry.action, keyEquivalent: entry.key)
        mi.target = h
        menu.addItem(mi)
    }
    menu.addItem(NSMenuItem.separator())
    let quitItem = NSMenuItem(title: "退出", action: #selector(h.quit), keyEquivalent: "q")
    quitItem.target = h
    menu.addItem(quitItem)
    item.menu = menu
    h.menu = menu
    Timer.scheduledTimer(timeInterval: 1.0, target: h, selector: #selector(h.statusTick), userInfo: nil, repeats: true)
}

final class MenuBarHandler: NSObject {
    static let shared = MenuBarHandler()
    var engine: GuardianEngine?
    var panelWindow: NSWindow?
    var statusItem: NSStatusItem?
    var statusMenuItem: NSMenuItem?
    var menu: NSMenu?
    private var lastState: Bool?

    @objc func statusTick() {
        guard let engine = engine else { return }
        let locked = engine.runtime.isLocked
        if locked != lastState {
            lastState = locked
            updateIcon()
            statusMenuItem?.title = locked ? "状态：已锁定" : "状态：运行中"
        }
    }

    func updateIcon() {
        guard let button = statusItem?.button else { return }
        let locked = engine?.runtime.isLocked ?? false
        let name = locked ? "lock.fill" : "lock.shield.fill"
        if let img = NSImage(systemSymbolName: name, accessibilityDescription: locked ? "已锁定" : "运行中") {
            img.size = NSSize(width: 18, height: 18)
            button.image = img
        }
    }

    @objc func togglePanel() {
        guard let window = panelWindow else { return }
        if window.isVisible {
            window.orderOut(nil)
        } else {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    @objc func lockNow() {
        engine?.manualLock()
        guard let window = panelWindow else { return }
        window.orderOut(nil)
    }

    @objc func quit() {
        NSApp.terminate(nil)
    }
}

if mode == "smoke" {
    exit(SmokeVerifier.run())
}

let coordinator = AppCoordinator(mode: mode)
coordinator.start()

switch mode {
case "guardian":
    let lock = SingleInstanceLock(name: AppInfo.guardianLockName)
    if !lock.isOwner { exit(0) }
    let settingsView = SettingsView(
        engine: coordinator.engine,
        onLaunchWatchdog: { ProcessLauncher.launch(mode: "watchdog") }
    )
    let window = runSwiftUIWindow(
        title: AppInfo.appName,
        size: NSSize(width: 900, height: 620),
        showDock: false,
        startApp: false,
        content: settingsView,
        configure: { win in
            win.delegate = WindowDelegate.shared
            WindowDelegate.shared.onResignKey = { settingsView.flushPendingSave() }
        }
    )
    MenuBarHandler.shared.panelWindow = window
    setupMenuBar(engine: coordinator.engine)
    NSApp.run()
case "watchdog":
    let lock = SingleInstanceLock(name: AppInfo.watchdogLockName)
    if !lock.isOwner { exit(0) }
    _ = runSwiftUIWindow(
        title: "\(AppInfo.appName) · Watchdog",
        size: NSSize(width: 420, height: 220),
        showDock: false,
        content: WatchdogView()
    )
case "quizdemo":
    let demoURL = URL(fileURLWithPath: NSTemporaryDirectory())
        .appendingPathComponent("ssm-quiz-demo-\(UUID().uuidString).db")
    let demoEngine = GuardianEngine(store: SQLiteStore(databaseURL: demoURL))
    var demoSettings = demoEngine.settings
    demoSettings.childProfile.gradeBand = GradeBands.primaryUpper
    demoSettings.enabledSubjects = Subjects.all
    demoSettings.allowedDifficulties = PolicyCatalog.allowedDifficulties(for: GradeBands.primaryUpper)
    demoEngine.updateSettings(demoSettings)
    demoEngine.manualLock()
    _ = demoEngine.startQuiz(subject: Subjects.math, difficulty: Difficulties.easy, force: true)
    _ = runSwiftUIWindow(
        title: "学生屏幕管理 · 答题体验预览",
        size: NSSize(width: 760, height: 900),
        showDock: true,
        content: LockShellView(engine: demoEngine, onStateChange: {})
    )
case "lock":
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    coordinator.ensureLockShell()
    app.activate(ignoringOtherApps: true)
    app.run()
default:
        let lock = SingleInstanceLock(name: AppInfo.guardianLockName)
        if !lock.isOwner { exit(0) }
        let settingsView = SettingsView(
            engine: coordinator.engine,
            onLaunchWatchdog: { ProcessLauncher.launch(mode: "watchdog") }
        )
        let window = runSwiftUIWindow(
            title: AppInfo.appName,
            size: NSSize(width: 900, height: 620),
            showDock: false,
            startApp: false,
            content: settingsView,
            configure: { win in
                win.delegate = WindowDelegate.shared
                WindowDelegate.shared.onResignKey = { settingsView.flushPendingSave() }
            }
        )
        MenuBarHandler.shared.panelWindow = window
        setupMenuBar(engine: coordinator.engine)
        NSApp.run()
}

// MARK: - Window Delegate

final class WindowDelegate: NSObject, NSWindowDelegate {
    static let shared = WindowDelegate()
    var onResignKey: (() -> Void)?

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        onResignKey?()
        sender.orderOut(nil)
        return false
    }

    func windowDidResignKey(_ notification: Notification) {
        onResignKey?()
    }
}
