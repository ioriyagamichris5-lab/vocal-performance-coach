import SwiftUI

@MainActor
struct LiveCoachingView: View {
    @Environment(LocalizationManager.self) private var localization
    @Environment(CoachController.self) private var controller

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header

                PitchContourView(
                    readings: controller.pitchReadings,
                    events: controller.liveEvents
                )

                metrics

                transport

                liveObservations
            }
            .padding(.bottom, 18)
        }
        .scrollIndicators(.hidden)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Text(localization.text(.liveTitle))
                    .font(.system(size: 25, weight: .semibold, design: .rounded))
                    .foregroundStyle(LiquidGlassTheme.textPrimary)

                Text(localization.text(.liveSubtitle))
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(LiquidGlassTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            statusPill
        }
        .padding(.horizontal, 4)
        .padding(.top, 4)
    }

    private var statusPill: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(statusColor)
                .frame(width: 7, height: 7)
                .shadow(color: statusColor.opacity(0.65), radius: 7)

            Text(localization.text(statusKey))
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(LiquidGlassTheme.textSecondary)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
        .liquidGlassPill(tint: statusColor)
    }

    private var metrics: some View {
        HStack(spacing: 8) {
            MetricTile(
                title: localization.text(.metricPitch),
                value: pitchValue,
                detail: pitchDetail,
                accent: LiquidGlassTheme.cyan,
                systemImage: "tuningfork"
            )

            MetricTile(
                title: localization.text(.metricPace),
                value: paceValue,
                detail: localization.text(.unitSyllablesPerSecond),
                accent: LiquidGlassTheme.mint,
                systemImage: "metronome"
            )

            MetricTile(
                title: localization.text(.metricStrain),
                value: strainValue,
                detail: strainDetail,
                accent: LiquidGlassTheme.coral,
                systemImage: "waveform.path.ecg"
            )
        }
    }

    private var transport: some View {
        GlassCard(padding: 18) {
            VStack(spacing: 14) {
                HStack {
                    Text(localization.text(.elapsed))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(LiquidGlassTheme.textTertiary)

                    Spacer()

                    Text(AppFormatting.duration(controller.elapsed, locale: localization.language.locale))
                        .font(.system(size: 18, weight: .semibold, design: .monospaced))
                        .foregroundStyle(LiquidGlassTheme.textPrimary)
                        .environment(\.layoutDirection, .leftToRight)
                }

                if controller.recordingState == .idle {
                    recordButton
                } else {
                    activeTransport
                }

                Text(localization.text(hintKey))
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(LiquidGlassTheme.textTertiary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var recordButton: some View {
        Button {
            Task {
                await controller.startRecording(defaultName: defaultSessionName())
            }
        } label: {
            ZStack {
                Circle()
                    .stroke(LiquidGlassTheme.cyan.opacity(0.14), lineWidth: 12)
                    .frame(width: 82, height: 82)

                Circle()
                    .fill(
                        LinearGradient(
                            colors: [LiquidGlassTheme.cyanIce, LiquidGlassTheme.cyan],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 66, height: 66)
                    .shadow(color: LiquidGlassTheme.cyan.opacity(0.34), radius: 20, y: 8)

                Image(systemName: "mic.fill")
                    .font(.system(size: 25, weight: .semibold))
                    .foregroundStyle(LiquidGlassTheme.obsidian)
            }
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .animation(LiquidGlassTheme.spring, value: controller.recordingState)
        .accessibilityLabel(localization.text(.accessibilityRecord))
    }

    private var activeTransport: some View {
        HStack(spacing: 18) {
            GlassIconButton(
                systemImage: controller.isPaused ? "play.fill" : "pause.fill",
                accessibilityLabel: controller.isPaused
                    ? localization.text(.accessibilityResume)
                    : localization.text(.accessibilityPause),
                tint: LiquidGlassTheme.cyanIce
            ) {
                if controller.isPaused {
                    controller.resumeRecording()
                } else {
                    controller.pauseRecording()
                }
            }

            Button {
                controller.stopRecording()
            } label: {
                ZStack {
                    Circle()
                        .fill(LiquidGlassTheme.coral.opacity(0.13))
                        .frame(width: 62, height: 62)

                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(LiquidGlassTheme.coral)
                        .frame(width: 21, height: 21)
                        .shadow(color: LiquidGlassTheme.coral.opacity(0.32), radius: 12)
                }
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(localization.text(.accessibilityStop))
        }
        .animation(LiquidGlassTheme.spring, value: controller.recordingState)
    }

    private var liveObservations: some View {
        GlassCard(padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                Text(localization.text(.liveEventsTitle))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(LiquidGlassTheme.textSecondary)

                if controller.liveEvents.isEmpty {
                    Text(localization.text(.noLiveEvents))
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(LiquidGlassTheme.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 4)
                } else {
                    ForEach(controller.liveEvents.suffix(4)) { event in
                        EventObservationRow(
                            event: event,
                            timestampText: AppFormatting.timestamp(
                                event.timestamp,
                                locale: localization.language.locale
                            ),
                            title: localization.text(event.type.titleKey),
                            detail: localization.text(event.type.coachingKey)
                        )
                    }
                }
            }
        }
    }

    private var pitchValue: String {
        guard let note = controller.note, let octave = controller.octave else {
            return localization.text(.pitchWaiting)
        }
        return "\(localization.language.noteName(note))\(octave)"
    }

    private var pitchDetail: String {
        guard let frequency = controller.frequency else {
            return localization.text(.pitchWaiting)
        }
        return "\(AppFormatting.number(frequency, locale: localization.language.locale)) \(localization.text(.unitHz))"
    }

    private var paceValue: String {
        guard controller.pace > 0 else {
            return localization.text(.paceWaiting)
        }
        return AppFormatting.number(controller.pace, locale: localization.language.locale)
    }

    private var strainValue: String {
        guard controller.recordingState != .idle else {
            return localization.text(.strainWaiting)
        }
        return "\(AppFormatting.percent(controller.strain, locale: localization.language.locale))\(localization.text(.unitPercent))"
    }

    private var strainDetail: String {
        if controller.recordingState == .idle {
            return localization.text(.strainWaiting)
        }
        if controller.strain >= 0.66 {
            return localization.text(.strainHigh)
        }
        if controller.strain >= 0.35 {
            return localization.text(.strainModerate)
        }
        return localization.text(.strainLow)
    }

    private var statusKey: Strings.Key {
        switch controller.recordingState {
        case .idle: .idle
        case .recording: .recording
        case .paused: .paused
        }
    }

    private var statusColor: Color {
        switch controller.recordingState {
        case .idle: LiquidGlassTheme.textTertiary
        case .recording: LiquidGlassTheme.cyan
        case .paused: LiquidGlassTheme.amber
        }
    }

    private var hintKey: Strings.Key {
        switch controller.recordingState {
        case .idle: .liveReadyHint
        case .recording: .liveRecordingHint
        case .paused: .livePausedHint
        }
    }

    private func defaultSessionName() -> String {
        let formatter = DateFormatter()
        formatter.locale = localization.language.locale
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return localization.format(.newTakeName, formatter.string(from: Date()))
    }
}
