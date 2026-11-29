import SwiftUI

struct EyeCareView: View {
    let tip: EyeCareTip
    let onComplete: () -> Void

    @State private var countdown = 30

    var body: some View {
        VStack(spacing: DS.Spacing.xxl) {
            Spacer()

            Image(systemName: tip.icon)
                .font(.system(size: 64))
                .foregroundStyle(DS.Color.accentGreen)
                .padding(.bottom, DS.Spacing.xs)
                .accessibilityLabel(tipCategoryLabel(tip.category))

            Text("护眼小课堂")
                .font(.title.bold())
                .foregroundStyle(DS.Color.textPrimaryDark)

            Text(categoryLabel(tip.category))
                .font(.title3)
                .foregroundStyle(DS.Color.accentGreen)

            ZStack {
                RoundedRectangle(cornerRadius: DS.Radius.xl)
                    .fill(DS.Color.cardDark)
                    .shadow(color: .black.opacity(0.35), radius: 14, y: 3)
                    .overlay(RoundedRectangle(cornerRadius: DS.Radius.xl).stroke(DS.Color.cardBorderDark, lineWidth: 1))

                VStack(spacing: DS.Spacing.md) {
                    Image(systemName: "eye.fill")
                        .font(.title)
                        .foregroundStyle(DS.Color.accentGreen)
                        .accessibilityHidden(true)

                    Text(tip.text)
                        .font(.title2.weight(.medium))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, DS.Spacing.xl)
                        .lineSpacing(8)
                        .foregroundStyle(DS.Color.textPrimaryDark)
                }
                .padding(DS.Spacing.xxl)
            }
            .frame(maxWidth: 520)
            .padding(.horizontal, 40)

            Spacer()

            VStack(spacing: DS.Spacing.sm) {
                HStack {
                    Button("跳过") {
                        onComplete()
                    }
                    .buttonStyle(.bordered)
                    .tint(DS.Color.accentGreen)
                    .controlSize(.large)
                    .font(.title3)
                    .keyboardShortcut(.escape)

                    Spacer()

                    Text("看完啦，马上休息...")
                        .font(.body)
                        .foregroundStyle(DS.Color.textSecondaryDark)
                }
                .padding(.horizontal, 40)

                GeometryReader { geo in
                    ProgressView(value: Double(30 - countdown), total: 30)
                        .tint(DS.Color.accentGreen)
                        .frame(maxWidth: min(geo.size.width * 0.6, 400))
                        .frame(maxWidth: .infinity)
                }
                .frame(height: 20)

                Text("\(countdown) 秒")
                    .font(.title3.weight(.medium))
                    .foregroundStyle(DS.Color.accentGreen)
                    .accessibilityLabel("剩余\(countdown)秒")
            }
            .padding(.bottom, 60)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.04, green: 0.06, blue: 0.12).ignoresSafeArea())
        .onAppear {
            startCountdown()
        }
    }

    private func startCountdown() {
        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { timer in
            countdown -= 1
            if countdown <= 0 {
                timer.invalidate()
                onComplete()
            }
        }
    }

    private func categoryLabel(_ category: String) -> String {
        switch category {
        case "posture": return "姿势与习惯"
        case "rest": return "用眼休息"
        case "nutrition": return "营养与饮食"
        case "environment": return "环境与光线"
        case "outdoor": return "户外活动"
        case "hygiene": return "卫生习惯"
        case "knowledge": return "护眼知识"
        case "health": return "视力健康"
        default: return category
        }
    }

    private func tipCategoryLabel(_ category: String) -> String {
        "\(categoryLabel(category))提示"
    }
}
