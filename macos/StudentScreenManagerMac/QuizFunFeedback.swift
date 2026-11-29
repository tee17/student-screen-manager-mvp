import AppKit
import SwiftUI

// MARK: - Sound Feedback

enum QuizSoundEffect: String {
    case correct = "Tink"
    case wrong = "Basso"
    case complete = "Hero"
}

enum QuizSoundPlayer {
    static func play(_ effect: QuizSoundEffect, enabled: Bool) {
        guard enabled else { return }
        NSSound(named: NSSound.Name(effect.rawValue))?.play()
    }
}

// MARK: - Progress and Combo

struct QuizProgressStrip: View {
    let current: Int
    let total: Int

    var body: some View {
        HStack(spacing: 7) {
            ForEach(0..<max(total, 1), id: \.self) { index in
                Capsule()
                    .fill(fill(for: index))
                    .frame(height: 13)
                    .overlay(
                        Capsule()
                            .stroke(DS.Color.clayBorder.opacity(0.45), lineWidth: 1)
                    )
                    .shadow(color: DS.ClayShadow.cardOuter.opacity(0.35), radius: 3, x: 0, y: 2)
                    .animation(.spring(response: 0.35, dampingFraction: 0.75), value: current)
            }
        }
    }

    private func fill(for index: Int) -> Color {
        if index < current { return DS.Color.success }
        if index == current { return DS.Color.accent }
        return DS.Color.clayPressed
    }
}

struct ComboBadge: View {
    let count: Int
    @State private var bump = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "flame.fill")
                .font(.system(size: 13, weight: .heavy))
            Text("\(count) 连对")
                .font(.rounded(13, weight: .heavy))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [DS.Color.accent, DS.Color.error],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
        )
        .overlay(Capsule().stroke(.white.opacity(0.45), lineWidth: 1))
        .shadow(color: DS.Color.accent.opacity(0.35), radius: 6, x: 0, y: 3)
        .scaleEffect(bump ? 1.12 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.55), value: bump)
        .onAppear {
            bump = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                bump = false
            }
        }
        .onChange(of: count) { oldValue, newValue in
            guard newValue > oldValue else { return }
            bump = false
            DispatchQueue.main.async {
                bump = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                bump = false
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("连续答对 \(count) 题")
    }
}

// MARK: - Confetti

struct ConfettiBurst: View {
    let trigger: Int

    private let colors: [Color] = [
        DS.Color.primary,
        DS.Color.accent,
        DS.Color.success,
        DS.Color.error,
        DS.Color.primaryLight,
        DS.Color.accentLight,
    ]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<30, id: \.self) { index in
                    ConfettiParticle(
                        index: index,
                        area: geo.size,
                        color: colors[index % colors.count]
                    )
                }
            }
            .allowsHitTesting(false)
        }
        .id(trigger)
        .accessibilityHidden(true)
    }
}

private struct ConfettiParticle: View {
    let index: Int
    let area: CGSize
    let color: Color
    @State private var expanded = false

    private var angle: Double {
        Double.pi * 2 * Double(index) / 30 + Double(index % 4) * 0.17
    }

    private var distance: Double {
        85 + Double(index % 8) * 17
    }

    private var fall: Double {
        35 + Double(index % 6) * 13
    }

    var body: some View {
        Group {
            if index % 3 == 0 {
                Circle().fill(color)
            } else {
                RoundedRectangle(cornerRadius: 2)
                    .fill(color)
            }
        }
        .frame(width: size.width, height: size.height)
        .position(x: area.width / 2, y: area.height / 2)
        .offset(
            x: expanded ? cos(angle) * distance : 0,
            y: expanded ? sin(angle) * distance + fall : 0
        )
        .rotationEffect(.degrees(expanded ? Double(index * 47) : 0))
        .opacity(expanded ? 0 : 1)
        .onAppear {
            withAnimation(.easeOut(duration: 0.95 + Double(index % 4) * 0.08)) {
                expanded = true
            }
        }
    }

    private var size: CGSize {
        let width = 6 + index % 4 * 2
        let height = index % 3 == 0 ? width : 10 + index % 3 * 3
        return CGSize(width: width, height: height)
    }
}

// MARK: - Wrong Answer Motion

struct ShakeEffect: AnimatableModifier {
    var shakeCount: CGFloat

    var animatableData: CGFloat {
        get { shakeCount }
        set { shakeCount = newValue }
    }

    func body(content: Content) -> some View {
        content.offset(x: sin(shakeCount * .pi * 4) * 8)
    }
}

// MARK: - Completion Celebration

struct QuizCompletionStats {
    let success: Bool
    let earnedMinutes: Int
    let correctCount: Int
    let total: Int
    let bestCombo: Int
}

struct QuizCompletionOverlay: View {
    let stats: QuizCompletionStats
    @State private var appeared = false

    var body: some View {
        ZStack {
            DS.Color.textPrimary.opacity(0.16)
                .ignoresSafeArea()

            VStack(spacing: DS.Spacing.md) {
                ZStack {
                    Circle()
                        .fill((stats.success ? DS.Color.accent : DS.Color.primary).opacity(0.16))
                        .frame(width: 112, height: 112)
                    Circle()
                        .stroke((stats.success ? DS.Color.accent : DS.Color.primary).opacity(0.28), lineWidth: 2)
                        .frame(width: 92, height: 92)
                    Image(systemName: stats.success ? "trophy.fill" : "heart.fill")
                        .font(.system(size: 54, weight: .bold))
                        .foregroundStyle(stats.success ? DS.Color.accent : DS.Color.primary)
                        .scaleEffect(appeared ? 1 : 0.45)
                        .rotationEffect(.degrees(appeared ? 0 : -12))
                }

                Text(stats.success ? "闯关成功！" : "差一点点！")
                    .font(.rounded(30, weight: .heavy))
                    .foregroundStyle(DS.Color.textPrimary)

                Text("答对 \(stats.correctCount)/\(stats.total) 题 · 最佳 \(stats.bestCombo) 连击")
                    .font(.rounded(16, weight: .semibold))
                    .foregroundStyle(DS.Color.textSecondary)

                HStack(spacing: DS.Spacing.xs) {
                    Image(systemName: stats.success ? "clock.badge.checkmark.fill" : "clock.badge.exclamationmark.fill")
                        .font(.system(size: 18, weight: .bold))
                    Text(stats.success ? "+\(stats.earnedMinutes) 分钟" : "休息 1 分钟再来")
                        .font(.rounded(22, weight: .heavy))
                        .monospacedDigit()
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: stats.success
                                    ? [DS.Color.accent, DS.Color.accentLight]
                                    : [DS.Color.primary, DS.Color.primaryLight],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                )

                Text(stats.success ? "奖励已到账，去玩吧！" : "没关系，下一次一定更棒。")
                    .font(.rounded(15, weight: .semibold))
                    .foregroundStyle(DS.Color.textSecondary)
            }
            .padding(.horizontal, 34)
            .padding(.vertical, 30)
            .background(DS.Color.clay)
            .cornerRadius(DS.Radius.xxl)
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.xxl)
                    .stroke(DS.Color.clayBorder, lineWidth: DS.Border.regular)
            )
            .shadow(color: DS.Color.shadowOuter.opacity(0.55), radius: 24, x: 0, y: 14)
            .scaleEffect(appeared ? 1 : 0.82)
            .opacity(appeared ? 1 : 0)
            .animation(.spring(response: 0.42, dampingFraction: 0.72), value: appeared)
            .onAppear { appeared = true }
            .accessibilityElement(children: .combine)
        }
    }
}
