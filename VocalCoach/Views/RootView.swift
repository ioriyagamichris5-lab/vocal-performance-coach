import SwiftUI
import UIKit

@MainActor
struct RootView: View {
    private enum Section: String, CaseIterable, Identifiable {
        case live
        case history

        var id: String { rawValue }
    }

    @Environment(LocalizationManager.self) private var localization
    @Environment(CoachController.self) private var controller
    @State private var selectedSection: Section = .live
    @State private var presentsSettings = false

    var body: some View {
        ZStack {
            AmbientObsidianBackground()

            LiquidGlassContainer(spacing: 18) {
                VStack(spacing: 14) {
                    topBar

                    Group {
                        switch selectedSection {
                        case .live:
                            LiveCoachingView()
                                .transition(.opacity.combined(with: .scale(scale: 0.985)))
                        case .history:
                            HistoryView()
                                .transition(.opacity.combined(with: .scale(scale: 0.985)))
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    bottomNavigation
                }
                .padding(.horizontal, 14)
                .padding(.top, 8)
                .padding(.bottom, 10)
            }
        }
        .preferredColorScheme(.dark)
        .animation(LiquidGlassTheme.spring, value: selectedSection)
        .sheet(isPresented: $presentsSettings) {
            SettingsView()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.hidden)
                .presentationBackground(.ultraThinMaterial)
        }
        .sheet(
            isPresented: Binding(
                get: { controller.presentsReview },
                set: { controller.presentsReview = $0 }
            )
        ) {
            if let session = controller.currentSession {
                SessionReviewView(session: session)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.hidden)
                    .presentationBackground(.ultraThinMaterial)
            }
        }
        .alert(localization.text(.errorTitle), isPresented: errorBinding) {
            if controller.microphonePermissionDenied {
                Button(localization.text(.openSettings)) {
                    guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
                    UIApplication.shared.open(settingsURL)
                }
            }
            Button(localization.text(.done), role: .cancel) {
                controller.clearError()
            }
        } message: {
            Text(localization.text(controller.errorMessageKey ?? .recordingError))
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            LanguageSwitcher(selected: localization.language) { language in
                withAnimation(LiquidGlassTheme.spring) {
                    localization.select(language)
                }
            }

            Spacer(minLength: 8)

            GlassIconButton(
                systemImage: "slider.horizontal.3",
                accessibilityLabel: localization.text(.accessibilitySettings)
            ) {
                presentsSettings = true
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .liquidGlassPill()
    }

    private var bottomNavigation: some View {
        HStack(spacing: 6) {
            navigationButton(
                section: .live,
                title: localization.text(.live),
                systemImage: "waveform"
            )
            navigationButton(
                section: .history,
                title: localization.text(.history),
                systemImage: "clock.arrow.circlepath"
            )
        }
        .padding(5)
        .liquidGlassPill()
    }

    private func navigationButton(
        section: Section,
        title: String,
        systemImage: String
    ) -> some View {
        Button {
            withAnimation(LiquidGlassTheme.spring) {
                selectedSection = section
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .semibold))

                Text(title)
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(
                selectedSection == section
                    ? LiquidGlassTheme.textPrimary
                    : LiquidGlassTheme.textTertiary
            )
            .frame(maxWidth: .infinity)
            .frame(height: 36)
            .background {
                if selectedSection == section {
                    Capsule()
                        .fill(LiquidGlassTheme.cyan.opacity(0.13))
                        .overlay {
                            Capsule()
                                .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
                        }
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
            section == .live
                ? localization.text(.accessibilityLive)
                : localization.text(.accessibilityHistory)
        )
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { controller.errorMessageKey != nil },
            set: { isPresented in
                if !isPresented {
                    controller.clearError()
                }
            }
        )
    }
}
