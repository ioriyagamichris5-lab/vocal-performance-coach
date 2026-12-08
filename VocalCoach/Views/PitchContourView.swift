import SwiftUI

@MainActor
struct PitchContourView: View {
    @Environment(LocalizationManager.self) private var localization
    let readings: [PitchReading]
    let events: [VocalEvent]

    var body: some View {
        GlassCard(padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(localization.text(.pitchContourTitle))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(LiquidGlassTheme.textPrimary)

                        Text(localization.text(.pitchContourSubtitle))
                            .font(.system(size: 10, weight: .regular))
                            .foregroundStyle(LiquidGlassTheme.textTertiary)
                    }

                    Spacer(minLength: 10)

                    Text(localization.text(.timeDirection))
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(LiquidGlassTheme.textTertiary)
                        .environment(\.layoutDirection, .leftToRight)
                }

                GeometryReader { geometry in
                    ZStack {
                        Canvas { context, size in
                            draw(
                                in: &context,
                                size: size,
                                visibleStart: visibleStart,
                                visibleEnd: visibleEnd,
                                minimumMIDI: minimumMIDI,
                                maximumMIDI: maximumMIDI
                            )
                        }

                        if readings.isEmpty {
                            Text(localization.text(.liveNoSignal))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(LiquidGlassTheme.textTertiary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .liquidGlassPill()
                        }
                    }
                }
                .frame(height: 210)
                .environment(\.layoutDirection, .leftToRight)
            }
        }
    }

    private var visibleEnd: TimeInterval {
        max(12, readings.last?.timestamp ?? 12)
    }

    private var visibleStart: TimeInterval {
        max(0, visibleEnd - 12)
    }

    private var visibleReadings: [PitchReading] {
        readings.filter { $0.timestamp >= visibleStart }
    }

    private var minimumMIDI: Double {
        let voiced = visibleReadings.filter(\.isVoiced).map(\.midi)
        guard let minimum = voiced.min() else {
            return 52
        }
        return max(24, minimum - 2)
    }

    private var maximumMIDI: Double {
        let voiced = visibleReadings.filter(\.isVoiced).map(\.midi)
        guard let minimum = voiced.min(), let maximum = voiced.max() else {
            return 72
        }
        return min(88, max(maximum + 2, minimum + 7))
    }

    private func draw(
        in context: inout GraphicsContext,
        size: CGSize,
        visibleStart: TimeInterval,
        visibleEnd: TimeInterval,
        minimumMIDI: Double,
        maximumMIDI: Double
    ) {
        let horizontalInset: CGFloat = 8
        let verticalInset: CGFloat = 8
        let chartRect = CGRect(
            x: horizontalInset,
            y: verticalInset,
            width: max(1, size.width - horizontalInset * 2),
            height: max(1, size.height - verticalInset * 2)
        )
        let timeSpan = max(0.001, visibleEnd - visibleStart)
        let midiSpan = max(1, maximumMIDI - minimumMIDI)

        func xPosition(for timestamp: TimeInterval) -> CGFloat {
            chartRect.minX + CGFloat((timestamp - visibleStart) / timeSpan) * chartRect.width
        }

        func yPosition(for midi: Double) -> CGFloat {
            chartRect.maxY - CGFloat((midi - minimumMIDI) / midiSpan) * chartRect.height
        }

        var gridPath = Path()
        let firstGridMIDI = Int(ceil(minimumMIDI / 3) * 3)
        var gridMIDI = firstGridMIDI
        while gridMIDI <= Int(maximumMIDI) {
            let y = yPosition(for: Double(gridMIDI))
            gridPath.move(to: CGPoint(x: chartRect.minX, y: y))
            gridPath.addLine(to: CGPoint(x: chartRect.maxX, y: y))
            gridMIDI += 3
        }
        context.stroke(
            gridPath,
            with: .color(LiquidGlassTheme.textTertiary.opacity(0.13)),
            lineWidth: 0.7
        )

        for event in events where event.timestamp >= visibleStart {
            let x = xPosition(for: event.timestamp)
            switch event.type {
            case .verseEndRushing:
                let band = CGRect(
                    x: x - 3,
                    y: chartRect.minY,
                    width: 6,
                    height: chartRect.height
                )
                context.fill(
                    Path { path in
                        path.addRect(band)
                    },
                    with: .color(LiquidGlassTheme.amber.opacity(0.10 + event.severity * 0.08))
                )
            case .highNoteStrain:
                var marker = Path()
                marker.move(to: CGPoint(x: x, y: chartRect.minY))
                marker.addLine(to: CGPoint(x: x - 4, y: chartRect.minY - 5))
                marker.addLine(to: CGPoint(x: x + 4, y: chartRect.minY - 5))
                marker.closeSubpath()
                context.fill(marker, with: .color(LiquidGlassTheme.coral.opacity(0.76)))
            case .pitchInstability, .shortBreathPause:
                break
            }
        }

        guard readings.count >= 2 else { return }

        for index in 1..<readings.count {
            let previous = readings[index - 1]
            let current = readings[index]
            guard previous.isVoiced, current.isVoiced else { continue }
            guard previous.timestamp >= visibleStart else { continue }

            let start = CGPoint(
                x: xPosition(for: previous.timestamp),
                y: yPosition(for: previous.midi)
            )
            let end = CGPoint(
                x: xPosition(for: current.timestamp),
                y: yPosition(for: current.midi)
            )

            var segment = Path()
            segment.move(to: start)
            segment.addLine(to: end)

            let midpointStability = (previous.stability + current.stability) / 2
            let midpointStrain = (previous.strain + current.strain) / 2
            let color: Color
            if midpointStrain >= 0.62 {
                color = LiquidGlassTheme.coral
            } else if midpointStability < 0.62 {
                color = LiquidGlassTheme.amber
            } else {
                color = LiquidGlassTheme.cyan
            }

            context.stroke(
                segment,
                with: .color(color.opacity(0.92)),
                style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round)
            )
        }

        if let latest = readings.last, latest.isVoiced {
            let point = CGPoint(
                x: xPosition(for: latest.timestamp),
                y: yPosition(for: latest.midi)
            )
            context.fill(
                Path(ellipseIn: CGRect(x: point.x - 4, y: point.y - 4, width: 8, height: 8)),
                with: .color(LiquidGlassTheme.cyanIce)
            )
            context.addFilter(.blur(radius: 5))
            context.fill(
                Path(ellipseIn: CGRect(x: point.x - 7, y: point.y - 7, width: 14, height: 14)),
                with: .color(LiquidGlassTheme.cyan.opacity(0.24))
            )
        }
    }
}
