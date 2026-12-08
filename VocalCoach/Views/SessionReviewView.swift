import AVFAudio
import AVFoundation
import Observation
import SwiftUI

@Observable
@MainActor
final class SessionPlaybackController {
    private(set) var currentTime: TimeInterval = 0
    private(set) var isPlaying = false
    private(set) var duration: TimeInterval = 0

    private var player: AVAudioPlayer?
    private var timer: Timer?
    private var loopStart: TimeInterval?
    private var loopEnd: TimeInterval?

    func load(url: URL) throws {
        stop()
        timer?.invalidate()
        timer = nil

        let audioPlayer = try AVAudioPlayer(contentsOf: url)
        audioPlayer.prepareToPlay()
        player = audioPlayer
        duration = audioPlayer.duration
        currentTime = 0
        isPlaying = false
    }

    func togglePlayback() {
        if isPlaying {
            pause()
        } else {
            play()
        }
    }

    func play() {
        guard let player else { return }
        // A manual play always resumes the full take instead of an issue loop.
        loopStart = nil
        loopEnd = nil
        if currentTime >= duration - 0.05 {
            currentTime = 0
        }
        activateAudioSession()
        player.currentTime = currentTime
        player.play()
        isPlaying = true
        startTimer()
    }

    func pause() {
        player?.pause()
        isPlaying = false
    }

    func stop() {
        player?.stop()
        currentTime = 0
        loopStart = nil
        loopEnd = nil
        isPlaying = false
        deactivateAudioSession()
    }

    func seek(to time: TimeInterval, clearsLoop: Bool = true) {
        guard let player else { return }
        if clearsLoop {
            loopStart = nil
            loopEnd = nil
        }
        let clampedTime = min(max(time, 0), duration)
        player.currentTime = clampedTime
        currentTime = clampedTime
    }

    func playIssue(_ event: VocalEvent) {
        guard let player else { return }
        let requestedStart = min(max(0, event.timestamp - 1.5), duration)
        let requestedEnd = min(duration, requestedStart + 4)
        let end = max(requestedStart, requestedEnd)

        loopStart = requestedStart
        loopEnd = end
        seek(to: requestedStart, clearsLoop: false)
        activateAudioSession()
        player.play()
        isPlaying = true
        startTimer()
    }

    private func activateAudioSession() {
        let session = AVAudioSession.sharedInstance()
        // Review playback uses the default mode so the speaker output is honoured,
        // and keeps A2DP so Bluetooth headphones can be used.
        try? session.setCategory(
            .playAndRecord,
            mode: .default,
            options: [.defaultToSpeaker, .allowBluetoothA2DP]
        )
        try? session.setActive(true)
    }

    private func deactivateAudioSession() {
        try? AVAudioSession.sharedInstance().setActive(
            false,
            options: .notifyOthersOnDeactivation
        )
    }

    private func startTimer() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 0.04, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
    }

    private func tick() {
        guard let player else { return }
        currentTime = player.currentTime

        if let loopStart, let loopEnd, currentTime >= loopEnd {
            player.currentTime = loopStart
            currentTime = loopStart
            player.play()
            return
        }

        if !player.isPlaying {
            isPlaying = false
            timer?.invalidate()
            timer = nil
        }
    }
}

@MainActor
struct SessionReviewView: View {
    @Environment(LocalizationManager.self) private var localization
    @Environment(CoachController.self) private var controller
    let session: VocalSession

    @State private var playback = SessionPlaybackController()
    @State private var selectedEventID: UUID?
    @State private var exportURL: URL?
    @State private var playbackFailed = false

    var body: some View {
        ZStack {
            AmbientObsidianBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    scorecard
                    waveformCard
                    issueSection
                }
                .padding(18)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
        }
        .preferredColorScheme(.dark)
        .task {
            do {
                let url = try controller.sessionStore.audioURL(for: session)
                exportURL = url
                try playback.load(url: url)
            } catch {
                playbackFailed = true
            }
        }
        .onDisappear {
            playback.stop()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(localization.text(.reviewTitle))
                .font(.system(size: 25, weight: .semibold, design: .rounded))
                .foregroundStyle(LiquidGlassTheme.textPrimary)

            Text(session.name)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(LiquidGlassTheme.cyanIce)

            Text(
                localization.format(
                    .recordedAt,
                    AppFormatting.date(session.createdAt, locale: localization.language.locale)
                )
            )
            .font(.system(size: 11, weight: .regular))
            .foregroundStyle(LiquidGlassTheme.textTertiary)

            Text(localization.text(.reviewSubtitle))
                .font(.system(size: 12, weight: .regular))
                .foregroundStyle(LiquidGlassTheme.textSecondary)
                .padding(.top, 3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
    }

    private var scorecard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(localization.text(.scorecardTitle))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(LiquidGlassTheme.textPrimary)

                Text(localization.text(.scorecardSubtitle))
                    .font(.system(size: 10, weight: .regular))
                    .foregroundStyle(LiquidGlassTheme.textTertiary)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ScorecardMetric(
                    title: localization.text(.pitchStability),
                    value: "\(AppFormatting.percent(session.metrics.pitchStability, locale: localization.language.locale))\(localization.text(.unitPercent))",
                    grade: grade(for: session.metrics.pitchStability),
                    accent: LiquidGlassTheme.cyan
                )

                ScorecardMetric(
                    title: localization.text(.strainCount),
                    value: "\(session.metrics.strainCount)",
                    grade: strainGrade,
                    accent: LiquidGlassTheme.coral
                )

                ScorecardMetric(
                    title: localization.text(.pacingConsistency),
                    value: "\(AppFormatting.percent(session.metrics.pacingConsistency, locale: localization.language.locale))\(localization.text(.unitPercent))",
                    grade: grade(for: session.metrics.pacingConsistency),
                    accent: LiquidGlassTheme.mint
                )

                ScorecardMetric(
                    title: localization.text(.averageBreathPause),
                    value: "\(AppFormatting.number(session.metrics.averageBreathPause, locale: localization.language.locale, fractionDigits: 2)) \(localization.text(.unitSeconds))",
                    grade: breathGrade,
                    accent: LiquidGlassTheme.amber
                )
            }
        }
    }

    private var waveformCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(localization.text(.waveformTitle))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(LiquidGlassTheme.textPrimary)

                    Text(localization.text(.waveformSubtitle))
                        .font(.system(size: 10, weight: .regular))
                        .foregroundStyle(LiquidGlassTheme.textTertiary)
                }

                if playbackFailed {
                    Text(localization.text(.playbackError))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(LiquidGlassTheme.coral)
                } else {
                    WaveformScrubber(
                        samples: session.waveform,
                        duration: session.duration,
                        currentTime: playback.currentTime,
                        events: session.events,
                        selectedEventID: selectedEventID,
                        onSeek: { playback.seek(to: $0) },
                        onSelectEvent: { event in
                            selectedEventID = event.id
                            playback.playIssue(event)
                        }
                    )

                    playbackControls
                }

                Text(localization.text(.playbackHint))
                    .font(.system(size: 10, weight: .regular))
                    .foregroundStyle(LiquidGlassTheme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var playbackControls: some View {
        HStack(spacing: 14) {
            Button {
                playback.togglePlayback()
            } label: {
                Image(systemName: playback.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(LiquidGlassTheme.obsidian)
                    .frame(width: 46, height: 46)
                    .background {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [LiquidGlassTheme.cyanIce, LiquidGlassTheme.cyan],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
            }
            .buttonStyle(.plain)

            Button {
                playback.stop()
            } label: {
                Image(systemName: "stop.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(LiquidGlassTheme.textPrimary)
                    .frame(width: 42, height: 42)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .liquidGlassPill(interactive: true)

            Spacer()

            if let exportURL {
                ShareLink(item: exportURL) {
                    Label(localization.text(.exportAudio), systemImage: "square.and.arrow.up")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(LiquidGlassTheme.textPrimary)
                        .padding(.horizontal, 14)
                        .frame(height: 40)
                }
                .buttonStyle(.plain)
                .liquidGlassPill(interactive: true)
            }
        }
    }

    private var issueSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(localization.text(.issues))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(LiquidGlassTheme.textPrimary)

                Spacer()

                Text("\(session.events.count)")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(LiquidGlassTheme.textSecondary)
            }

            if session.events.isEmpty {
                GlassCard {
                    Label {
                        Text(localization.text(.noIssuesSummary))
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(LiquidGlassTheme.textSecondary)
                    } icon: {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(LiquidGlassTheme.mint)
                    }
                }
            } else {
                ForEach(session.events) { event in
                    Button {
                        selectedEventID = event.id
                        playback.playIssue(event)
                    } label: {
                        GlassCard(padding: 16) {
                            VStack(alignment: .leading, spacing: 9) {
                                HStack(spacing: 9) {
                                    Circle()
                                        .fill(event.type.accentColor)
                                        .frame(width: 8, height: 8)

                                    Text(localization.text(event.type.titleKey))
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(LiquidGlassTheme.textPrimary)

                                    Spacer()

                                    Text(
                                        localization.format(
                                            .issueAt,
                                            AppFormatting.timestamp(event.timestamp, locale: localization.language.locale)
                                        )
                                    )
                                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                                    .foregroundStyle(LiquidGlassTheme.textTertiary)
                                    .environment(\.layoutDirection, .leftToRight)
                                }

                                Text(localization.text(event.type.descriptionKey))
                                    .font(.system(size: 11, weight: .regular))
                                    .foregroundStyle(LiquidGlassTheme.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)

                                Text(localization.text(event.type.coachingKey))
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(event.type.accentColor)
                                    .fixedSize(horizontal: false, vertical: true)

                                HStack {
                                    Text(metricDescription(for: event))
                                    Spacer()
                                    Text(
                                        localization.format(
                                            .severity,
                                            "\(AppFormatting.percent(event.severity, locale: localization.language.locale))\(localization.text(.unitPercent))"
                                        )
                                    )
                                }
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(LiquidGlassTheme.textTertiary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func grade(for score: Double) -> String {
        switch PerformanceGrade(score: score, hasData: session.metrics.analyzedDuration > 0.5) {
        case .excellent: localization.text(.scoreExcellent)
        case .good: localization.text(.scoreGood)
        case .needsAttention: localization.text(.scoreNeedsAttention)
        case .unavailable: localization.text(.scoreUnavailable)
        }
    }

    private var strainGrade: String {
        switch session.metrics.strainCount {
        case 0: localization.text(.scoreExcellent)
        case 1...2: localization.text(.scoreGood)
        default: localization.text(.scoreNeedsAttention)
        }
    }

    private var breathGrade: String {
        guard session.metrics.averageBreathPause > 0 else {
            return localization.text(.scoreUnavailable)
        }
        if session.metrics.averageBreathPause >= 0.75 {
            return localization.text(.scoreExcellent)
        }
        if session.metrics.averageBreathPause >= 0.40 {
            return localization.text(.scoreGood)
        }
        return localization.text(.scoreNeedsAttention)
    }

    private func metricDescription(for event: VocalEvent) -> String {
        switch event.type {
        case .pitchInstability:
            return localization.format(.metricJitter, event.metricValue)
        case .highNoteStrain:
            return localization.format(.metricBrightness, event.metricValue * 100)
        case .verseEndRushing:
            return localization.format(.metricPaceIncrease, event.metricValue * 100)
        case .shortBreathPause:
            return localization.format(.metricPauseDuration, event.metricValue)
        }
    }
}
