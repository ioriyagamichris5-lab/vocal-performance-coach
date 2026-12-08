import SwiftUI

extension VocalEventType {
    var titleKey: Strings.Key {
        switch self {
        case .pitchInstability: .eventPitchInstability
        case .highNoteStrain: .eventHighNoteStrain
        case .verseEndRushing: .eventVerseEndRushing
        case .shortBreathPause: .eventShortBreathPause
        }
    }

    var descriptionKey: Strings.Key {
        switch self {
        case .pitchInstability: .eventPitchInstabilityDescription
        case .highNoteStrain: .eventHighNoteStrainDescription
        case .verseEndRushing: .eventVerseEndRushingDescription
        case .shortBreathPause: .eventShortBreathPauseDescription
        }
    }

    var coachingKey: Strings.Key {
        switch self {
        case .pitchInstability: .coachingPitchWobble
        case .highNoteStrain: .coachingHighNoteStrain
        case .verseEndRushing: .coachingRushing
        case .shortBreathPause: .coachingBreathPause
        }
    }

    var accentColor: Color {
        switch self {
        case .pitchInstability: LiquidGlassTheme.amber
        case .highNoteStrain: LiquidGlassTheme.coral
        case .verseEndRushing: LiquidGlassTheme.amber
        case .shortBreathPause: LiquidGlassTheme.mint
        }
    }
}
