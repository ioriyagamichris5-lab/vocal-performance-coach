import SwiftUI

@main
@MainActor
struct VocalCoachApp: App {
    @State private var localization: LocalizationManager
    @State private var controller: CoachController

    init() {
        _localization = State(initialValue: LocalizationManager())
        _controller = State(initialValue: CoachController())
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(localization)
                .environment(controller)
                .environment(\.locale, localization.language.locale)
                .environment(\.layoutDirection, localization.language.layoutDirection)
                .tint(LiquidGlassTheme.cyan)
        }
    }
}
