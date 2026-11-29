import AppKit
import Carbon
import Foundation
import SwiftUI

private final class LockWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

final class AppCoordinator: ObservableObject {
    let mode: String
    let store: SQLiteStore
    let engine: GuardianEngine

    private var timer: Timer?
    private var lastTick = Date()
    private var lockWindows: [NSWindow] = []
    private var lockCloseDeadline: Date?

    init(mode: String) {
        self.mode = mode
        self.store = SQLiteStore(databaseURL: AppInfo.databaseURL)
        self.engine = GuardianEngine(store: store)
    }

    func start() {
        lastTick = Date()

        if mode == "guardian" {
            startGuardianLoop()
            LaunchAgentManager.applyAutoStart(enabled: engine.settings.timePolicy.autoStartEnabled)
        } else if mode == "watchdog" {
            startWatchdogLoop()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func ensureLockShell() {
        guard engine.runtime.isLocked else {
            closeLockShell()
            return
        }

        if !lockWindows.isEmpty {
            return
        }

        MediaPauser.pauseAll()

        let savedInputSource = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue()

        lockWindows = NSScreen.screens.enumerated().map { index, screen in
            let view = LockShellView(engine: engine, onStateChange: { [weak self] in
                self?.refreshLockShell(force: true)
            })
            let window = LockWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            window.level = .screenSaver + 1
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            window.backgroundColor = .black
            window.isOpaque = true
            window.ignoresMouseEvents = false
            window.contentView = NSHostingView(rootView: view)
            window.setFrameOrigin(screen.frame.origin)
            if index == 0 {
                window.makeKeyAndOrderFront(nil)
            } else {
                window.orderFrontRegardless()
            }
            return window
        }
        Logger.info("锁屏窗口已创建，共 \(lockWindows.count) 个屏幕。")

        if let source = savedInputSource {
            DispatchQueue.main.async {
                TISSelectInputSource(source)
            }
        }

        sleepComputer()
    }

    func closeLockShell() {
        lockWindows.forEach { $0.orderOut(nil) }
        lockWindows.removeAll()
        lockCloseDeadline = nil
    }

    func refreshLockShell(force: Bool = false) {
        if engine.runtime.isLocked {
            lockCloseDeadline = nil
            ensureLockShell()
            return
        }

        if force || lockWindows.isEmpty {
            lockCloseDeadline = nil
            closeLockShell()
            return
        }

        // Keep the lock shell visible briefly so the quiz completion celebration
        // can finish before the window disappears.
        if lockCloseDeadline == nil {
            lockCloseDeadline = Date().addingTimeInterval(2.0)
        }
        if let deadline = lockCloseDeadline, Date() >= deadline {
            lockCloseDeadline = nil
            closeLockShell()
        }
    }

    private func sleepComputer() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
            process.arguments = ["pmset", "sleepnow"]
            try? process.run()
        }
    }

    private func startGuardianLoop() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            let now = Date()
            let deltaMinutes = now.timeIntervalSince(self.lastTick) / 60
            self.lastTick = now
            self.engine.tick(elapsedMinutes: deltaMinutes)
            self.engine.autoStartQuizIfNeeded()
            self.refreshLockShell()
        }
    }

    private func startWatchdogLoop() {
        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { _ in
            if !ProcessLauncher.isGuardianAlive() {
                ProcessLauncher.launch(mode: "guardian")
                Logger.info("watchdog: guardian not alive, relaunched.")
            }
        }
    }
}
