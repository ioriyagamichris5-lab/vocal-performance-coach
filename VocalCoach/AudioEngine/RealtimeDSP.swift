import Accelerate
import Foundation

/// Result of one YIN fundamental-frequency estimate.
struct YinPitchResult: Equatable {
    let frequency: Double
    let probability: Double
    let rmsDB: Double
}

/// Reusable real-input FFT analyzer for spectral tilt and spectral flux.
///
/// The real-to-complex transform follows Apple's "dc-nyt" split-complex layout:
/// even time-domain samples form the real part, odd samples the imaginary part.
/// After `vDSP_fft_zrip` the DC component lives in `realp[0]`, Nyquist in
/// `imagp[0]`, and every interior bin keeps its complex value in place.
final class SpectralTiltAnalyzer {
    struct Result: Equatable {
        let highToLowEnergyRatio: Double
        let spectralFlux: Double
        let highFrequencyEnergy: Double
        let lowFrequencyEnergy: Double
    }

    private let sampleRate: Double
    private let fftSize: Int
    private let halfSize: Int
    private let log2n: vDSP_Length
    private let fftSetup: FFTSetup
    private let hannWindow: [Float]
    private var windowedInput: [Float]
    private var complexInput: [DSPComplex]
    private var realOutput: [Float]
    private var imaginaryOutput: [Float]
    private var previousMagnitudes: [Float]
    private var hasPreviousMagnitudes = false

    init(sampleRate: Double, fftSize: Int = 2_048) {
        precondition(fftSize > 0 && fftSize.nonzeroBitCount == 1)
        self.sampleRate = sampleRate
        self.fftSize = fftSize
        self.halfSize = fftSize / 2
        self.log2n = vDSP_Length(UInt32(fftSize.trailingZeroBitCount))
        self.fftSetup = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2))!
        // The symmetric (denormalised) Hann window:
        //     w[i] = 0.5 - 0.5 * cos(2 * pi * i / (N - 1))
        // It is computed here instead of with `vDSP_hann_window` because the
        // Swift overlay changed the flag parameter of that function between
        // SDKs (OptionSet in older SDKs, Int32 in newer ones).
        var window = [Float](repeating: 0, count: fftSize)
        let denominator = Double(max(fftSize - 1, 1))
        for index in 0..<fftSize {
            let phase = 2 * Double.pi * Double(index) / denominator
            window[index] = Float(0.5 - 0.5 * cos(phase))
        }
        self.hannWindow = window
        self.windowedInput = [Float](repeating: 0, count: fftSize)
        self.complexInput = [DSPComplex](
            repeating: DSPComplex(real: 0, imag: 0),
            count: halfSize
        )
        self.realOutput = [Float](repeating: 0, count: halfSize)
        self.imaginaryOutput = [Float](repeating: 0, count: halfSize)
        self.previousMagnitudes = [Float](repeating: 0, count: halfSize)
    }

    deinit {
        vDSP_destroy_fftsetup(fftSetup)
    }

    func analyze(samples: [Float]) -> Result {
        let availableCount = min(samples.count, fftSize)
        guard availableCount > 0 else {
            return Result(
                highToLowEnergyRatio: 0,
                spectralFlux: 0,
                highFrequencyEnergy: 0,
                lowFrequencyEnergy: 0
            )
        }

        // Only the newest samples are analysed so the spectrum never lags behind
        // the live frame. Older content is zero padded into the analysis window.
        let startIndex = samples.count - availableCount
        for index in 0..<fftSize {
            if index < availableCount {
                windowedInput[index] = samples[startIndex + index] * hannWindow[index]
            } else {
                windowedInput[index] = 0
            }
        }

        // Even samples in the real part, odd samples in the imaginary part.
        for index in 0..<halfSize {
            complexInput[index] = DSPComplex(
                real: windowedInput[2 * index],
                imag: windowedInput[2 * index + 1]
            )
        }

        realOutput.withUnsafeMutableBufferPointer { realPointer in
            imaginaryOutput.withUnsafeMutableBufferPointer { imaginaryPointer in
                complexInput.withUnsafeBufferPointer { complexPointer in
                    var splitComplex = DSPSplitComplex(
                        realp: realPointer.baseAddress!,
                        imagp: imaginaryPointer.baseAddress!
                    )

                    vDSP_ctoz(
                        complexPointer.baseAddress!,
                        2,
                        &splitComplex,
                        1,
                        vDSP_Length(halfSize)
                    )

                    vDSP_fft_zrip(
                        fftSetup,
                        &splitComplex,
                        1,
                        log2n,
                        FFTDirection(kFFTDirection_Forward)
                    )
                }
            }
        }

        var currentMagnitudes = [Float](repeating: 0, count: halfSize)
        var positiveFlux: Float = 0
        var magnitudeSum: Float = 0

        for index in 0..<halfSize {
            let magnitude: Float
            if index == 0 {
                // Bin 0 carries DC in the real part; the imaginary part is Nyquist.
                magnitude = abs(realOutput[0]) * 2
            } else {
                magnitude = hypot(realOutput[index], imaginaryOutput[index]) * 2
            }

            currentMagnitudes[index] = magnitude
            magnitudeSum += magnitude

            let difference = magnitude - previousMagnitudes[index]
            if difference > 0 {
                positiveFlux += difference
            }
        }

        let binWidth = sampleRate / Double(fftSize)
        let lowLowBin = max(0, Int(100 / binWidth))
        let lowHighBin = min(halfSize - 1, Int(500 / binWidth))
        let highLowBin = max(0, Int(2_000 / binWidth))
        let highHighBin = min(halfSize - 1, Int(5_000 / binWidth))

        var lowEnergy = 0.0
        var highEnergy = 0.0

        if lowLowBin <= lowHighBin {
            for index in lowLowBin...lowHighBin {
                let magnitude = Double(currentMagnitudes[index])
                lowEnergy += magnitude * magnitude
            }
        }

        if highLowBin <= highHighBin {
            for index in highLowBin...highHighBin {
                let magnitude = Double(currentMagnitudes[index])
                highEnergy += magnitude * magnitude
            }
        }

        let flux = hasPreviousMagnitudes && magnitudeSum > 1e-9
            ? Double(positiveFlux / magnitudeSum)
            : 0
        let ratio = highEnergy / max(lowEnergy, 1e-9)
        previousMagnitudes = currentMagnitudes
        hasPreviousMagnitudes = true

        return Result(
            highToLowEnergyRatio: ratio,
            spectralFlux: flux,
            highFrequencyEnergy: highEnergy,
            lowFrequencyEnergy: lowEnergy
        )
    }
}

/// Stateless DSP primitives used by the rolling real-time analyzer.
enum RealtimeDSP {
    /// YIN fundamental-frequency estimator using the cumulative mean normalized
    /// difference function and parabolic interpolation around the selected lag.
    static func yinPitch(samples: [Float], sampleRate: Double) -> YinPitchResult? {
        guard samples.count >= 512, sampleRate > 0 else { return nil }

        var rms: Float = 0
        vDSP_rmsqv(samples, 1, &rms, vDSP_Length(samples.count))
        let rmsDB = 20 * log10(max(Double(rms), 1e-9))

        let minimumFrequency = 70.0
        let maximumFrequency = 1_000.0

        // Work on the newest window so the estimate is not delayed by the buffer.
        let analysisCount = min(samples.count, 2_048)
        let offset = samples.count - analysisCount
        let minimumLag = max(2, Int(sampleRate / maximumFrequency))
        let maximumLag = min(Int(sampleRate / minimumFrequency), analysisCount / 2)
        guard maximumLag > minimumLag else { return nil }

        let windowLength = min(analysisCount - maximumLag, max(768, analysisCount / 2))
        guard windowLength >= 256 else { return nil }

        var difference = [Float](repeating: 0, count: maximumLag + 1)

        samples.withUnsafeBufferPointer { buffer in
            guard let baseAddress = buffer.baseAddress else { return }
            let base = baseAddress.advanced(by: offset)
            for lag in 1...maximumLag {
                var distance: Float = 0
                vDSP_distancesq(
                    base,
                    1,
                    base.advanced(by: lag),
                    1,
                    &distance,
                    vDSP_Length(windowLength)
                )
                difference[lag] = distance
            }
        }

        var normalizedDifference = [Float](repeating: 1, count: maximumLag + 1)
        var runningSum: Float = 0

        for lag in 1...maximumLag {
            runningSum += difference[lag]
            if runningSum > 1e-12 {
                normalizedDifference[lag] = difference[lag] * Float(lag) / runningSum
            }
        }

        let threshold: Float = 0.12
        var selectedLag: Int?
        var crossedThreshold = false
        var lag = minimumLag

        while lag <= maximumLag {
            if normalizedDifference[lag] < threshold {
                selectedLag = lag
                break
            }
            lag += 1
        }

        if let candidate = selectedLag {
            crossedThreshold = true
            var localMinimum = candidate
            while localMinimum < maximumLag,
                  normalizedDifference[localMinimum + 1] < normalizedDifference[localMinimum] {
                localMinimum += 1
            }
            selectedLag = localMinimum
        } else {
            var minimumLagIndex = minimumLag
            var minimumValue = normalizedDifference[minimumLag]
            for candidate in (minimumLag + 1)...maximumLag where normalizedDifference[candidate] < minimumValue {
                minimumLagIndex = candidate
                minimumValue = normalizedDifference[candidate]
            }
            selectedLag = minimumLagIndex
        }

        guard let selectedLag else { return nil }
        let rawProbability = Double(1 - normalizedDifference[selectedLag])
        let probability = crossedThreshold ? rawProbability : rawProbability * 0.72
        guard probability >= 0.52 else {
            return YinPitchResult(frequency: 0, probability: probability, rmsDB: rmsDB)
        }

        var refinedLag = Double(selectedLag)
        if selectedLag > minimumLag, selectedLag < maximumLag {
            let left = Double(normalizedDifference[selectedLag - 1])
            let center = Double(normalizedDifference[selectedLag])
            let right = Double(normalizedDifference[selectedLag + 1])
            let denominator = left - 2 * center + right

            if abs(denominator) > 1e-12 {
                refinedLag += 0.5 * (left - right) / denominator
            }
        }

        let frequency = sampleRate / max(refinedLag, 1)
        guard frequency >= minimumFrequency, frequency <= maximumFrequency else {
            return YinPitchResult(frequency: 0, probability: probability, rmsDB: rmsDB)
        }

        return YinPitchResult(
            frequency: frequency,
            probability: probability,
            rmsDB: rmsDB
        )
    }

    static func pitchDescription(frequency: Double) -> (midi: Double, note: String, octave: Int, cents: Double) {
        let midi = 69 + 12 * log2(frequency / 440)
        let nearestMidi = midi.rounded()
        let noteIndex = Int((nearestMidi.truncatingRemainder(dividingBy: 12) + 12).truncatingRemainder(dividingBy: 12))
        let noteNames = ["C", "C♯", "D", "D♯", "E", "F", "F♯", "G", "G♯", "A", "A♯", "B"]
        let octave = Int(floor(nearestMidi / 12)) - 1
        let cents = (midi - nearestMidi) * 100

        return (
            midi,
            noteNames[noteIndex],
            octave,
            cents
        )
    }
}

/// Stateful streaming analyzer that combines YIN, spectral tilt, onset detection,
/// breath-pause timing, and verse-end rushing detection.
final class RealtimeVocalAnalyzer {
    private struct PitchHistoryEntry {
        let timestamp: TimeInterval
        let cents: Double
    }

    private let sampleRate: Double
    private let spectralAnalyzer: SpectralTiltAnalyzer
    private var sampleHistory: [Float] = []
    private var pitchHistory: [PitchHistoryEntry] = []
    private var currentNoteIndex: Int?
    private var onsetTimes: [TimeInterval] = []
    private var lastOnsetTime = -Double.infinity
    private var lastActivityTime: TimeInterval?
    private var lastRMSDB = -120.0
    private var noiseFloorDB = -60.0
    private var lastPaceSampleTime = -Double.infinity
    private var fluxHistory: [Double] = []
    private var stabilityHistory: [Double] = []
    private var paceHistory: [Double] = []
    private var pauseDurations: [Double] = []
    private var eventCooldowns: [VocalEventType: TimeInterval] = [:]
    private var spectralBaseline: Double?
    private var startTime: TimeInterval?
    private var latestTimestamp: TimeInterval?
    private var latestBreathPauseStart: TimeInterval?

    private(set) var events: [VocalEvent] = []
    private var pendingEvents: [VocalEvent] = []
    var strainThreshold = 0.65
    var rushingSensitivity = 0.18

    init(sampleRate: Double) {
        self.sampleRate = sampleRate
        self.spectralAnalyzer = SpectralTiltAnalyzer(sampleRate: sampleRate)
    }

    /// Processes one audio block and returns the live frame plus any new events.
    func process(samples: [Float], timestamp: TimeInterval) -> (frame: AnalysisFrame, events: [VocalEvent]) {
        if startTime == nil {
            startTime = timestamp
        }
        latestTimestamp = timestamp

        sampleHistory.append(contentsOf: samples)
        if sampleHistory.count > 2_048 {
            sampleHistory.removeFirst(sampleHistory.count - 2_048)
        }

        var rms: Float = 0
        vDSP_rmsqv(samples, 1, &rms, vDSP_Length(samples.count))
        let rmsDB = 20 * log10(max(Double(rms), 1e-9))
        let waveformLevel = ((rmsDB + 60) / 60).clamped(to: 0...1)

        let spectral = spectralAnalyzer.analyze(samples: sampleHistory)
        let pitchResult = rmsDB > -48
            ? RealtimeDSP.yinPitch(samples: sampleHistory, sampleRate: sampleRate)
            : nil

        let isVoiced = pitchResult.map { $0.frequency > 0 && $0.probability >= 0.52 } ?? false
        if !isVoiced, rmsDB < -35 {
            noiseFloorDB = noiseFloorDB * 0.98 + rmsDB * 0.02
        }
        let energyThreshold = min(-28, max(-46, noiseFloorDB + 14))

        var frequency: Double?
        var midi: Double?
        var note: String?
        var octave: Int?
        var cents: Double?
        var stability = 0.0
        var strainScore = 0.0

        if isVoiced, let pitchResult {
            let description = RealtimeDSP.pitchDescription(frequency: pitchResult.frequency)
            frequency = pitchResult.frequency
            midi = description.midi
            note = description.note
            octave = description.octave
            cents = description.cents

            let noteIndex = Int(description.midi.rounded())
            if currentNoteIndex != noteIndex {
                currentNoteIndex = noteIndex
                pitchHistory.removeAll(keepingCapacity: true)
            }

            pitchHistory.append(PitchHistoryEntry(timestamp: timestamp, cents: description.cents))
            pitchHistory.removeAll { timestamp - $0.timestamp > 0.42 }

            // Jitter measures the wobble around the note's own average pitch, so a
            // consistently flat or sharp note is not mistaken for instability.
            let centValues = pitchHistory.map(\.cents)
            let averageCents = centValues.reduce(0, +) / Double(max(centValues.count, 1))
            let jitter = centValues.map { abs($0 - averageCents) }.max() ?? 0
            stability = (1 - jitter / 60).clamped(to: 0...1)

            let historyDuration = (pitchHistory.last?.timestamp ?? timestamp)
                - (pitchHistory.first?.timestamp ?? timestamp)
            if historyDuration >= 0.15 {
                stabilityHistory.append(stability)
            }

            if historyDuration >= 0.28,
               jitter >= 32,
               canEmit(.pitchInstability, at: timestamp, cooldown: 1.1) {
                let severity = ((jitter - 25) / 70).clamped(to: 0...1)
                emit(
                    VocalEvent(
                        timestamp: max(0, timestamp - historyDuration),
                        duration: historyDuration,
                        type: .pitchInstability,
                        severity: severity,
                        metricValue: jitter
                    )
                )
            }
        } else {
            currentNoteIndex = nil
            pitchHistory.removeAll(keepingCapacity: true)
        }

        let previousBaseline = spectralBaseline
        if isVoiced, spectral.highToLowEnergyRatio > 0 {
            let baseline = spectralBaseline ?? spectral.highToLowEnergyRatio
            spectralBaseline = baseline * 0.94 + spectral.highToLowEnergyRatio * 0.06
        }

        if isVoiced, let frequency, let previousBaseline {
            let ratioScore = ((spectral.highToLowEnergyRatio - 0.012) / 0.18).clamped(to: 0...1)
            let amplitudeScore = ((rmsDB + 48) / 28).clamped(to: 0...1)
            let pitchScore = ((frequency - 160) / 360).clamped(to: 0...1)
            strainScore = ratioScore * (0.45 + 0.35 * amplitudeScore + 0.20 * pitchScore)

            let isBrightnessSpike = spectral.highToLowEnergyRatio > previousBaseline * 1.28
            if strainScore >= strainThreshold,
               isBrightnessSpike,
               frequency >= 200,
               canEmit(.highNoteStrain, at: timestamp, cooldown: 1.6) {
                emit(
                    VocalEvent(
                        timestamp: max(0, timestamp - 0.36),
                        duration: 0.36,
                        type: .highNoteStrain,
                        severity: strainScore,
                        metricValue: strainScore
                    )
                )
            }
        }

        fluxHistory.append(spectral.spectralFlux)
        if fluxHistory.count > 32 {
            fluxHistory.removeFirst(fluxHistory.count - 32)
        }

        let meanFlux = fluxHistory.reduce(0, +) / Double(max(fluxHistory.count, 1))
        let fluxThreshold = max(0.018, meanFlux * 1.55)
        let energyRose = rmsDB > lastRMSDB + 2.2
        let isOnset = rmsDB > energyThreshold
            && spectral.spectralFlux >= fluxThreshold
            && energyRose
            && timestamp - lastOnsetTime >= 0.12
            && (lastActivityTime.map { timestamp - $0 >= 0.10 } ?? true)

        if let lastActivityTime, timestamp - lastActivityTime > 0.35, rmsDB > energyThreshold {
            recordBreathPause(start: lastActivityTime, end: timestamp)
        }

        if isOnset {
            onsetTimes.append(timestamp)
            lastOnsetTime = timestamp

            if onsetTimes.count > 64 {
                onsetTimes.removeFirst(onsetTimes.count - 64)
            }
        }

        if rmsDB > energyThreshold {
            lastActivityTime = timestamp
        }

        let syllableRate = currentSyllableRate(at: timestamp)
        if timestamp - lastPaceSampleTime >= 0.24 {
            paceHistory.append(syllableRate)
            lastPaceSampleTime = timestamp

            if paceHistory.count > 80 {
                paceHistory.removeFirst(paceHistory.count - 80)
            }
        }

        lastRMSDB = rmsDB

        let frame = AnalysisFrame(
            timestamp: timestamp,
            frequency: frequency,
            midi: midi,
            note: note,
            octave: octave,
            cents: cents,
            stability: stability,
            strain: strainScore,
            spectralTilt: spectral.highToLowEnergyRatio,
            rmsDB: rmsDB,
            syllableRate: syllableRate,
            isVoiced: isVoiced,
            waveformLevel: waveformLevel
        )

        // The buffer is drained here, so the pending list is always empty
        // between calls and no emitted event can be lost or delivered twice.
        let emittedEvents = pendingEvents
        pendingEvents.removeAll(keepingCapacity: true)

        return (frame, emittedEvents)
    }

    func makeSummary() -> SessionMetrics {
        let averageStability = stabilityHistory.isEmpty
            ? 0
            : stabilityHistory.reduce(0, +) / Double(stabilityHistory.count)

        let validPaces = paceHistory.filter { $0 >= 0.2 }
        let pacingConsistency: Double
        if validPaces.count >= 3 {
            let mean = validPaces.reduce(0, +) / Double(validPaces.count)
            if mean > 0 {
                let variance = validPaces.reduce(0) { partial, value in
                    partial + pow(value - mean, 2)
                } / Double(validPaces.count)
                let coefficientOfVariation = sqrt(variance) / mean
                pacingConsistency = (1 - min(coefficientOfVariation, 1)).clamped(to: 0...1)
            } else {
                pacingConsistency = 0
            }
        } else {
            pacingConsistency = 0
        }

        let averagePause = pauseDurations.isEmpty
            ? 0
            : pauseDurations.reduce(0, +) / Double(pauseDurations.count)

        let analyzedDuration: TimeInterval
        if let startTime, let latestTimestamp {
            analyzedDuration = max(0, latestTimestamp - startTime)
        } else {
            analyzedDuration = 0
        }

        return SessionMetrics(
            pitchStability: averageStability,
            strainCount: events.filter { $0.type == .highNoteStrain }.count,
            pacingConsistency: pacingConsistency,
            averageBreathPause: averagePause,
            analyzedDuration: analyzedDuration
        )
    }

    /// Closes the timeline at the last analysed frame so a trailing breath gap is
    /// still reported when the take is stopped. Any newly emitted events are
    /// returned so the caller can persist them.
    func finalizePause() -> [VocalEvent] {
        // `process` drains the pending list after every block, so anything left
        // here was already delivered. Only the events emitted below are new.
        pendingEvents.removeAll(keepingCapacity: true)

        guard let timestamp = latestTimestamp else { return [] }
        guard let activityTime = lastActivityTime,
              timestamp - activityTime > 0.35 else { return [] }
        recordBreathPause(start: activityTime, end: timestamp)
        lastActivityTime = timestamp

        let emittedEvents = pendingEvents
        pendingEvents.removeAll(keepingCapacity: true)
        return emittedEvents
    }

    private func currentSyllableRate(at timestamp: TimeInterval) -> Double {
        guard let startTime else { return 0 }
        let windowStart = max(startTime, timestamp - 3)
        guard timestamp - windowStart >= 0.20 else { return 0 }

        let count = onsetTimes.filter { $0 >= windowStart && $0 <= timestamp }.count
        return Double(count) / 3.0
    }

    private func recordBreathPause(start: TimeInterval, end: TimeInterval) {
        let duration = end - start
        guard duration > 0.35 else { return }
        guard latestBreathPauseStart != start else { return }
        latestBreathPauseStart = start
        pauseDurations.append(duration)

        // Compare the syllable rate right before the break with the rate of the
        // preceding phrase. The windows adapt to however much history exists so
        // short takes are still evaluated.
        let recentWindow: TimeInterval = 1.5
        let baselineWindow: TimeInterval = 4.5
        let timelineStart = startTime ?? start
        let recentStart = max(timelineStart, start - recentWindow)
        let baselineStart = max(timelineStart, start - recentWindow - baselineWindow)

        let recentDuration = max(0.25, start - recentStart)
        let baselineDuration = max(0.25, recentStart - baselineStart)
        let recentOnsets = onsetTimes.filter { $0 >= recentStart && $0 <= start }.count
        let baselineOnsets = onsetTimes.filter { $0 >= baselineStart && $0 < recentStart }.count
        let recentRate = Double(recentOnsets) / recentDuration
        let baselineRate = Double(baselineOnsets) / baselineDuration

        if baselineOnsets >= 2, baselineRate >= 0.35 {
            let increase = (recentRate - baselineRate) / baselineRate
            if increase > rushingSensitivity,
               canEmit(.verseEndRushing, at: end, cooldown: 0.8) {
                emit(
                    VocalEvent(
                        timestamp: max(0, start - 1.5),
                        duration: min(1.5, duration),
                        type: .verseEndRushing,
                        severity: ((increase - rushingSensitivity) / 0.45).clamped(to: 0...1),
                        metricValue: increase
                    )
                )
            }
        }

        if canEmit(.shortBreathPause, at: end, cooldown: 0.5) {
            let severity = (1 - (duration - 0.35) / 2.1).clamped(to: 0.20...0.85)
            emit(
                VocalEvent(
                    timestamp: start,
                    duration: duration,
                    type: .shortBreathPause,
                    severity: severity,
                    metricValue: duration
                )
            )
        }
    }

    private func canEmit(
        _ type: VocalEventType,
        at timestamp: TimeInterval,
        cooldown: TimeInterval
    ) -> Bool {
        guard let lastEmission = eventCooldowns[type] else { return true }
        return timestamp - lastEmission >= cooldown
    }

    private func emit(_ event: VocalEvent) {
        events.append(event)
        pendingEvents.append(event)
        eventCooldowns[event.type] = event.timestamp + event.duration
    }
}
