import SwiftUI

struct WatchdogView: View {
    @State private var status = "正在检查 Guardian 状态..."

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("守护进程已启动")
                .font(.system(size: 26, weight: .bold))
            Text(status)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(24)
        .frame(width: 420, height: 220)
        .onAppear {
            status = ProcessLauncher.isGuardianAlive()
                ? "Guardian 正常运行。"
                : "Guardian 未运行，将由 Watchdog 尝试拉起。"
        }
    }
}
