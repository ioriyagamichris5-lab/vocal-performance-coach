import SwiftUI

@MainActor
struct GlassCard<Content: View>: View {
    private let padding: CGFloat
    private let content: Content

    init(padding: CGFloat = 20, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .liquidGlassCard()
    }
}

@MainActor
struct MetricTile: View {
    let title: String
    let value: String
    let detail: String
    let accent: Color
    let systemImage: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(accent)

                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(LiquidGlassTheme.textSecondary)
            }

            Text(value)
                .font(.system(size: 23, weight: .semibold, design: .rounded))
                .foregroundStyle(LiquidGlassTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .environment(\.layoutDirection, .leftToRight)

            Text(detail)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(LiquidGlassTheme.textTertiary)
                .lineLimit(1)
                .environment(\.layoutDirection, .leftToRight)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .liquidGlassPill(tint: accent)
        .accessibilityElement(children: .combine)
    }
}

@MainActor
struct GlassIconButton: View {
    let systemImage: String
    let accessibilityLabel: String
    var tint: Color = LiquidGlassTheme.textPrimary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .liquidGlassPill(interactive: true)
        .accessibilityLabel(accessibilityLabel)
    }
}

@MainActor
struct LanguageSwitcher: View {
    @Environment(LocalizationManager.self) private var localization
    let selected: AppLanguage
    let onSelect: (AppLanguage) -> Void

    var body: some View {
        HStack(spacing: 3) {
            ForEach(AppLanguage.allCases) { language in
                Button {
                    onSelect(language)
                } label: {
                    Text(language.displayName)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(
                            selected == language
                                ? LiquidGlassTheme.textPrimary
                                : LiquidGlassTheme.textTertiary
                        )
                        .frame(minWidth: language == .arabic ? 46 : 36, minHeight: 30)
                        .padding(.horizontal, 5)
                        .background {
                            if selected == language {
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                LiquidGlassTheme.cyan.opacity(0.24),
                                                LiquidGlassTheme.cyanIce.opacity(0.08)
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .overlay {
                                        Capsule()
                                            .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
                                    }
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(localization.text(.accessibilityLanguageSwitcher))
            }
        }
        .padding(4)
        .liquidGlassPill(interactive: true)
    }
}

@MainActor
struct EventObservationRow: View {
    let event: VocalEvent
    let timestampText: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(event.type.accentColor)
                .frame(width: 8, height: 8)
                .padding(.top, 6)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(LiquidGlassTheme.textPrimary)

                    Spacer(minLength: 10)

                    Text(timestampText)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(LiquidGlassTheme.textTertiary)
                        .environment(\.layoutDirection, .leftToRight)
                }

                Text(detail)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(LiquidGlassTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

@MainActor
struct ScorecardMetric: View {
    let title: String
    let value: String
    let grade: String
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(LiquidGlassTheme.textSecondary)

            Text(value)
                .font(.system(size: 25, weight: .semibold, design: .rounded))
                .foregroundStyle(LiquidGlassTheme.textPrimary)
                .environment(\.layoutDirection, .leftToRight)

            Text(grade)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .liquidGlassPill(tint: accent)
        .accessibilityElement(children: .combine)
    }
}
