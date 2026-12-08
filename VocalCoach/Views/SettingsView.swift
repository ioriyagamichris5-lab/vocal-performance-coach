import SwiftUI

@MainActor
struct SettingsView: View {
    @Environment(LocalizationManager.self) private var localization
    @Environment(CoachController.self) private var controller
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = controller.settings

        ZStack {
            AmbientObsidianBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(localization.text(.settingsTitle))
                                .font(.system(size: 24, weight: .semibold, design: .rounded))
                                .foregroundStyle(LiquidGlassTheme.textPrimary)

                            Text(localization.text(.settingsSubtitle))
                                .font(.system(size: 12, weight: .regular))
                                .foregroundStyle(LiquidGlassTheme.textSecondary)
                        }

                        Spacer(minLength: 12)

                        GlassIconButton(
                            systemImage: "xmark",
                            accessibilityLabel: localization.text(.close)
                        ) {
                            dismiss()
                        }
                    }
                    .padding(.horizontal, 4)

                    thresholdCard(threshold: $settings.strainThreshold)
                    sensitivityCard(sensitivity: $settings.rushingSensitivity)
                }
                .padding(20)
            }
            .scrollIndicators(.hidden)
        }
        .preferredColorScheme(.dark)
    }

    private func thresholdCard(threshold: Binding<Double>) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 15) {
                HStack {
                    Label {
                        Text(localization.text(.strainThreshold))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(LiquidGlassTheme.textPrimary)
                    } icon: {
                        Image(systemName: "waveform.path.ecg")
                            .foregroundStyle(LiquidGlassTheme.coral)
                    }

                    Spacer()

                    Text(
                        localization.format(
                            .thresholdPercent,
                            AppFormatting.percent(threshold.wrappedValue, locale: localization.language.locale)
                        )
                    )
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(LiquidGlassTheme.coral)
                    .environment(\.layoutDirection, .leftToRight)
                }

                Slider(
                    value: threshold,
                    in: 0.25...0.95,
                    step: 0.01
                )
                .tint(LiquidGlassTheme.coral)

                Text(localization.text(.strainThresholdHelp))
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(LiquidGlassTheme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onChange(of: threshold.wrappedValue) { _, _ in
            Task { @MainActor in
                controller.settingsChanged()
            }
        }
    }

    private func sensitivityCard(sensitivity: Binding<Double>) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 15) {
                HStack {
                    Label {
                        Text(localization.text(.rushingSensitivity))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(LiquidGlassTheme.textPrimary)
                    } icon: {
                        Image(systemName: "hare")
                            .foregroundStyle(LiquidGlassTheme.amber)
                    }

                    Spacer()

                    Text(
                        localization.format(
                            .sensitivityPercent,
                            AppFormatting.percent(sensitivity.wrappedValue, locale: localization.language.locale)
                        )
                    )
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(LiquidGlassTheme.amber)
                    .environment(\.layoutDirection, .leftToRight)
                }

                Slider(
                    value: sensitivity,
                    in: 0.05...0.60,
                    step: 0.01
                )
                .tint(LiquidGlassTheme.amber)

                Text(localization.text(.rushingSensitivityHelp))
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(LiquidGlassTheme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onChange(of: sensitivity.wrappedValue) { _, _ in
            Task { @MainActor in
                controller.settingsChanged()
            }
        }
    }
}
