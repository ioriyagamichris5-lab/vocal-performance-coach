import SwiftUI

@MainActor
struct WaveformScrubber: View {
    @Environment(LocalizationManager.self) private var localization
    let samples: [Float]
    let duration: TimeInterval
    let currentTime: TimeInterval
    let events: [VocalEvent]
    let selectedEventID: UUID?
    let onSeek: (TimeInterval) -> Void
    let onSelectEvent: (VocalEvent) -> Void

    var body: some View {
        VStack(spacing: 10) {
            GeometryReader { geometry in
                ZStack(alignment: .topLeading) {
                    Canvas { context, size in
                        drawWaveform(
                            in: &context,
                            size: size,
                            currentTime: currentTime
                        )
                    }
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                let width = geometry.size.width
                                guard width > 0 else { return }
                                let ratio = min(max(value.location.x / width, 0), 1)
                                onSeek(ratio * duration)
                            }
                    )

                    ForEach(events) { event in
                        Button {
                            onSelectEvent(event)
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(event.type.accentColor)
                                    .frame(width: selectedEventID == event.id ? 13 : 9, height: selectedEventID == event.id ? 13 : 9)
                                    .shadow(
                                        color: event.type.accentColor.opacity(selectedEventID == event.id ? 0.8 : 0.45),
                                        radius: selectedEventID == event.id ? 10 : 5
                                    )
                            }
                            .frame(width: 32, height: 32)
                            .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .position(
                            x: xPosition(for: event.timestamp, width: geometry.size.width),
                            y: 14
                        )
                        .accessibilityLabel(localization.text(.accessibilityIssueMarker))
                    }
                }
            }
            .frame(height: 116)
            .environment(\.layoutDirection, .leftToRight)

            HStack {
                Text(AppFormatting.timestamp(currentTime, locale: localization.language.locale))
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(LiquidGlassTheme.textTertiary)

                Spacer()

                Text(localization.text(.tapIssueMarker))
                    .font(.system(size: 10, weight: .regular))
                    .foregroundStyle(LiquidGlassTheme.textTertiary)
            }
            .environment(\.layoutDirection, .leftToRight)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(localization.text(.accessibilityWaveform))
    }

    private func xPosition(for timestamp: TimeInterval, width: CGFloat) -> CGFloat {
        guard duration > 0 else { return 0 }
        return min(max(timestamp / duration, 0), 1) * width
    }

    private func drawWaveform(
        in context: inout GraphicsContext,
        size: CGSize,
        currentTime: TimeInterval
    ) {
        let centerY = size.height / 2
        let maximumAmplitude = max(samples.map { abs($0) }.max() ?? 0, 0.01)
        let playheadX = duration > 0
            ? min(max(currentTime / duration, 0), 1) * size.width
            : 0

        var baseline = Path()
        baseline.move(to: CGPoint(x: 0, y: centerY))
        baseline.addLine(to: CGPoint(x: size.width, y: centerY))
        context.stroke(
            baseline,
            with: .color(LiquidGlassTheme.textTertiary.opacity(0.13)),
            lineWidth: 0.7
        )

        if !samples.isEmpty {
            drawBars(
                in: &context,
                size: size,
                centerY: centerY,
                maximumAmplitude: maximumAmplitude,
                playheadX: playheadX
            )
        }

        for event in events {
            let x = xPosition(for: event.timestamp, width: size.width)
            var marker = Path()
            marker.move(to: CGPoint(x: x, y: 25))
            marker.addLine(to: CGPoint(x: x, y: size.height - 4))
            context.stroke(
                marker,
                with: .color(event.type.accentColor.opacity(selectedEventID == event.id ? 0.42 : 0.16)),
                lineWidth: selectedEventID == event.id ? 1.4 : 0.8
            )
        }

        var playhead = Path()
        playhead.move(to: CGPoint(x: playheadX, y: 0))
        playhead.addLine(to: CGPoint(x: playheadX, y: size.height))
        context.stroke(
            playhead,
            with: .color(LiquidGlassTheme.textPrimary.opacity(0.72)),
            lineWidth: 1
        )
    }

    /// Draws the amplitude envelope. The issue markers and the playhead are
    /// drawn by the caller so they stay visible even for an empty waveform.
    private func drawBars(
        in context: inout GraphicsContext,
        size: CGSize,
        centerY: CGFloat,
        maximumAmplitude: Float,
        playheadX: CGFloat
    ) {
        let pixelWidth = max(1, Int(size.width))
        let horizontalStep = max(1, samples.count / pixelWidth)
        var index = 0

        while index < samples.count {
            let endIndex = min(index + horizontalStep, samples.count)
            var peak: Float = 0
            for sampleIndex in index..<endIndex {
                peak = max(peak, abs(samples[sampleIndex]))
            }

            let x = samples.count > 1
                ? CGFloat(index) / CGFloat(samples.count - 1) * size.width
                : 0
            let barWidth = max(1.2, size.width / CGFloat(max(samples.count / horizontalStep, 1)) * 0.58)
            let amplitude = CGFloat(peak / maximumAmplitude) * (size.height * 0.40)
            let bar = CGRect(
                x: x - barWidth / 2,
                y: centerY - amplitude,
                width: barWidth,
                height: max(1.5, amplitude * 2)
            )
            let color = x <= playheadX
                ? LiquidGlassTheme.cyan.opacity(0.82)
                : LiquidGlassTheme.cyan.opacity(0.25)

            context.fill(Path(roundedRect: bar, cornerRadius: barWidth / 2), with: .color(color))
            index = endIndex
        }
    }
}
